#!/usr/bin/env bash
# Keep stock Hyprlock available for static wallpapers and package upgrades.
local_lock="$HOME/.local/lib/hyprlock-video/hyprlock"
poster="$HOME/.cache/hypr/lock-wallpaper-HDMI-A-1"
video="$poster.rgb"
frame_bytes=$((360 * 576 * 3))
if [[ -s "$poster" && -f "$video" && -r "$video" && -x "$local_lock" && "$local_lock" -nt /usr/bin/hyprlock ]] &&
    bytes=$(stat -Lc %s -- "$video") &&
    ((bytes > 0 && bytes <= 1800 * frame_bytes && bytes % frame_bytes == 0)) &&
    [[ $(/usr/bin/hyprlock --version 2>&1) == 'Hyprlock version v0.9.8' ]] &&
    [[ $("$local_lock" --version 2>&1) == 'Hyprlock version v0.9.8' ]]; then
    "$local_lock" "$@" && exit 0
    printf 'Video locker failed. Retrying with system Hyprlock.\n' >&2
fi
exec /usr/bin/hyprlock "$@"
