#!/usr/bin/env bash

set -u

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
mode_config="$config_dir/modes/display-mode.conf"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/hypr"
state_file="$state_dir/display-mode"
shader_dir="$config_dir/shaders"

die() {
    notify-send -u critical "Display mode" "$1" 2>/dev/null || true
    printf '%s\n' "$1" >&2
    exit 1
}

modes() {
    awk -F '|' 'NF == 5 && $1 ~ /^[a-z][a-z0-9_-]*$/ && $2 != "" &&
        $3 ~ /^[0-9]+$/ && $4 ~ /^[0-9]+$/ && $5 ~ /^[a-zA-Z0-9_-]+$/' "$mode_config"
}

find_mode() {
    modes | awk -F '|' -v wanted="$1" '$1 == wanted { print; found=1 } END { exit !found }'
}

activate() {
    local mode label temperature gamma shader pid
    IFS='|' read -r mode label temperature gamma shader <<< "$1"
    pkill -x hyprsunset 2>/dev/null || true
    if [[ "$temperature" == 6500 && "$gamma" == 100 ]]; then
        hyprsunset -i >/dev/null 2>&1 &
    else
        hyprsunset -t "$temperature" -g "$gamma" >/dev/null 2>&1 &
    fi
    pid=$!
    sleep 0.25
    kill -0 "$pid" 2>/dev/null || return 1
    if [[ $shader != off ]]; then
        hyprshade on "$shader" >/dev/null 2>&1
    elif command -v hyprshade >/dev/null 2>&1; then
        hyprshade off >/dev/null 2>&1
    fi
}

apply_mode() {
    local mode="$1" entry label temperature gamma shader previous=standard old_entry pending
    entry=$(find_mode "$mode") || die "Unknown display mode: $mode"
    IFS='|' read -r mode label temperature gamma shader <<< "$entry"
    command -v hyprsunset >/dev/null 2>&1 || die "hyprsunset is not installed"
    if [[ $shader != off ]] && { ! command -v hyprshade >/dev/null || [[ ! -f $shader_dir/$shader.glsl ]]; }; then
        die "$label requires hyprshade and the $shader shader"
    fi
    mkdir -p "$state_dir" || die "Cannot create state directory"
    [[ -r $state_file ]] && previous=$(<"$state_file")
    old_entry=$(find_mode "$previous" || find_mode standard)
    pending=$(mktemp "$state_dir/.display-mode.XXXXXX") || die "Cannot create temporary state"
    if ! printf '%s\n' "$mode" > "$pending"; then
        unlink "$pending"
        die "Cannot write display state"
    fi
    if ! activate "$entry" || ! mv -T "$pending" "$state_file"; then
        unlink "$pending"
        [[ -n $old_entry ]] && activate "$old_entry" || die "$label failed and the previous mode could not be restored"
        die "$label failed. Restored previous mode."
    fi
    notify-send -t 1800 -u low "Display mode" "$label" 2>/dev/null || true
}

show_menu() {
    local current=""
    [[ -r "$state_file" ]] && current=$(<"$state_file")
    local selected
    selected=$(modes | awk -F '|' -v current="$current" '{
        marker = ($1 == current ? "●" : "○")
        print marker "  " $2 "\t" $1
    }' |
        wofi --dmenu --prompt "Display mode" --insensitive 2>/dev/null |
        awk -F '\t' '{ print $2 }' || true)
    [[ -z $selected ]] || apply_mode "$selected"
}

case "${1:-menu}" in
    menu) show_menu ;;
    restore)
        if [[ -r "$state_file" ]]; then
            apply_mode "$(<"$state_file")"
        else
            apply_mode standard
        fi
        ;;
    *) apply_mode "$1" ;;
esac
