#!/usr/bin/env bash
# Only called by an explicit dashboard action. All Lua inputs below are fixed presets.
set -eu
case "${1:-}" in
    Development) workspace=1; apps=(kitty 'kitty -e nvim' zen-browser) ;;
    Research) workspace=2; apps=(zen-browser okular obsidian) ;;
    Monitoring) workspace=3; apps=('kitty -e btop' 'kitty -e journalctl --user -f') ;;
    Communication) workspace=4; apps=(thunderbird vesktop telegram-desktop) ;;
    Focus) workspace=5; apps=('kitty -e nvim') ;;
    *) echo "Unknown workspace profile" >&2; exit 2 ;;
esac

commands=()
for app in "${apps[@]}"; do
    command -v "${app%% *}" >/dev/null || continue
    if [[ $app == 'kitty -e '* ]]; then
        tool=${app#kitty -e }
        command -v "${tool%% *}" >/dev/null || continue
    fi
    commands+=("$app")
done
if (( ! ${#commands[@]} )); then
    notify-send "Workspace profile" "No installed apps for $1" || true
    exit 1
fi
hyprctl eval "hl.dispatch(hl.dsp.focus({ workspace = '$workspace' }))"
for app in "${commands[@]}"; do
    hyprctl eval "hl.exec_cmd('$app', { workspace = '$workspace silent' })"
done
