#!/usr/bin/env bash
set -euo pipefail

monitor=$(kdialog \
    --menu 'Choose lockscreen monitor' \
    eDP-1 'Internal display (eDP-1)' \
    HDMI-A-1 'External display (HDMI-A-1)' \
    --title 'Choose monitor')

[[ -n "$monitor" ]] || exit 0

filter='Images (*.png *.jpg *.jpeg *.webp *.avif)'
if [[ "$monitor" == HDMI-A-1 ]]; then
    filter='Images and videos (*.png *.jpg *.jpeg *.webp *.avif *.mp4 *.webm)'
fi

wallpaper=$(kdialog \
    --getopenfilename "$HOME/Pictures/wallpaper" \
    "$filter" \
    --title "Choose lockscreen wallpaper for $monitor")

[[ -n "$wallpaper" ]] || exit 0
exec "$HOME/.config/hypr/scripts/lock-wallpaper-sync.sh" "$monitor" "$wallpaper"
