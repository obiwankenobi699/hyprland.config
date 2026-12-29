#!/usr/bin/env bash
set -euo pipefail

lock_cache="${XDG_CACHE_HOME:-$HOME/.cache}/hypr"

if [[ $# -ne 2 ]]; then
    printf 'Usage: %s MONITOR WALLPAPER_PATH\n' "$0" >&2
    exit 2
fi

monitor=$1
wallpaper=$2
case "$monitor" in
    eDP-1|HDMI-A-1) ;;
    *) printf 'Unsupported monitor: %s\n' "$monitor" >&2; exit 2 ;;
esac

lock_wallpaper="$lock_cache/lock-wallpaper-$monitor"

if [[ "$wallpaper" == "~/"* ]]; then
    wallpaper="$HOME/${wallpaper:2}"
fi

if [[ -z "$wallpaper" || ! -f "$wallpaper" ]]; then
    printf 'Waypaper wallpaper does not exist: %s\n' "${wallpaper:-<empty>}" >&2
    exit 1
fi

mkdir -p "$lock_cache"
case "${wallpaper,,}" in
    *.mp4|*.webm)
        if [[ "$monitor" != HDMI-A-1 ]]; then
            printf 'Video wallpapers require HDMI-A-1.\n' >&2
            exit 2
        fi
        # Prepare a bounded, silent RGB24 video outside the authentication process.
        staging=$(mktemp -d "$lock_cache/lock-video.XXXXXXXX")
        trap 'rm -f -- "$staging/loop.rgb" "$staging/poster.jpg"; rmdir -- "$staging"' EXIT
        ffmpeg -nostdin -loglevel error -xerror -protocol_whitelist file -i "$wallpaper" \
            -an -vf 'fps=30,scale=360:576:force_original_aspect_ratio=increase,crop=360:576' \
            -frames:v 1800 -pix_fmt rgb24 -f rawvideo "$staging/loop.rgb" \
            -an -frames:v 1 -q:v 3 "$staging/poster.jpg"
        [[ -s "$staging/loop.rgb" && -s "$staging/poster.jpg" ]]
        bytes=$(stat -c %s -- "$staging/loop.rgb")
        ((bytes % (360 * 576 * 3) == 0))
        mv -fT -- "$staging/poster.jpg" "$lock_wallpaper"
        mv -fT -- "$staging/loop.rgb" "$lock_wallpaper.rgb"
        exit 0
        ;;
esac
ln -sfn -- "$wallpaper" "$lock_wallpaper"
if [[ "$monitor" == HDMI-A-1 ]]; then
    rm -f -- "$lock_wallpaper.rgb"
fi
