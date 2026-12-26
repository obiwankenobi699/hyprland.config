#!/usr/bin/env bash
set -euo pipefail
umask 077
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
runtime="${XDG_RUNTIME_DIR:?}/clipcat"

if ! clipcatctl length >/dev/null 2>&1; then
    systemd-run --user --quiet --collect --unit=hypr-clipcat \
        -p RuntimeDirectory=clipcat -p RuntimeDirectoryMode=0700 -p PartOf=graphical-session.target \
        --setenv=WAYLAND_DISPLAY --setenv=XDG_SESSION_TYPE \
        /usr/bin/clipcatd --no-daemon --config "$root/config/clipcatd.toml" \
        --history-file "$runtime/history" || true
    for _ in {1..30}; do
        if clipcatctl length >/dev/null 2>&1; then break; fi
        sleep .1
    done
fi
if ! clipcatctl length >/dev/null 2>&1; then
    notify-send "Clipboard" "Clipcat unavailable. Check journalctl --user -u hypr-clipcat"
    exit 1
fi
[[ ${1:-picker} == start ]] && exit 0

menu=(rofi -no-config -dmenu -i -disable-history -format i -theme "$root/themes/current/rofi.rasi")
ids=()
rows=()
while IFS= read -r line; do
    [[ $line =~ ^([[:xdigit:]]+):\ (.*)$ ]] || continue
    ids+=("${BASH_REMATCH[1]}")
    preview=${BASH_REMATCH[2]}
    case $preview in
        '[image/'*) icon=󰋩 ;;
        http://*|https://*) icon=󰌷 ;;
        *) icon=󰈙 ;;
    esac
    rows+=("$icon  $preview")
done < <(clipcatctl list)
count=${#ids[@]}
(( count )) || rows+=("No history yet")
action=0
index=$(printf '%s\n' "${rows[@]}" | "${menu[@]}" -p "Clipboard · $count" \
    -mesg 'Alt+S Save    Alt+0–9 Recall    Delete Remove    Ctrl+Delete Clear' \
    -kb-screenshot '' -kb-remove-char-forward Control+d \
    -kb-custom-11 Alt+s -kb-custom-12 Delete -kb-custom-13 Control+Delete) || action=$?

if (( action >= 10 && action <= 19 )); then
    slot=$(( (action - 9) % 10 ))
    file="$runtime/register-$slot"
    if [[ -s $file ]]; then
        { IFS= read -r mime; wl-copy --type "$mime"; } < "$file"
    else
        notify-send Clipboard "Register $slot is empty"
    fi
    exit 0
elif (( action == 22 )); then
    answer=$(printf 'Cancel\nClear history\n' | "${menu[@]}" -no-custom -p 'Clear history?') || exit 0
    if [[ $answer == 1 ]]; then clipcatctl clear; fi
    exit 0
fi
[[ $index =~ ^[0-9]+$ ]] && (( index < count )) || exit 0
id=${ids[index]}
case $action in
    0) clipcatctl promote "$id" ;;
    21) clipcatctl remove "$id" ;;
    20)
        slot=$(printf '%s\n' {0..9} | "${menu[@]}" -no-custom -p 'Save to register') || exit 0
        [[ $slot =~ ^[0-9]$ ]] || exit 0
        clipcatctl promote "$id"
        tmp=$(mktemp "$runtime/save.XXXXXX")
        trap 'rm -f "$tmp"' EXIT
        types=$(wl-paste --list-types)
        [[ $types != *x-kde-passwordManagerHint* ]] || exit 1
        mime=$(grep -m1 -E '^(image/|text/plain)' <<< "$types")
        printf '%s\n' "$mime" > "$tmp"
        wl-paste --no-newline --type "$mime" >> "$tmp"
        (( $(stat -c %s "$tmp") <= 10485760 + ${#mime} + 1 )) || exit 1
        mv "$tmp" "$runtime/register-$slot"
        ;;
esac
