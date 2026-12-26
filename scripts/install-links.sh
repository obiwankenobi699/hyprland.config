#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
config=${XDG_CONFIG_HOME:-$HOME/.config}
backup="$config/.hypr-link-backups"
apps=(btop fastfetch kitty Kvantum nvim quickshell rofi swaync tmux waybar wofi yazi)
action=${1:---dry-run}
case "$action" in
    --dry-run|--install) ;;
    --restore) [[ -d $backup ]] || exit 0 ;;
    *) echo "Usage: $0 [--dry-run|--install|--restore]" >&2; exit 2 ;;
esac
for app in "${apps[@]}"; do
    path="$config/$app"
    saved="$backup/$app"
    source_dir="$root/$app"
    linked=false
    if [[ -L $path && $path -ef $source_dir ]]; then linked=true; fi
    if [[ $action == --restore ]]; then
        [[ -f $saved.managed ]] || continue
        if $linked; then
            unlink "$path"
        elif [[ -e $path || -L $path ]]; then
            echo "Preserving changed path $path" >&2
            continue
        fi
        if [[ -e $saved || -L $saved ]]; then mv -T -- "$saved" "$path"; fi
        unlink "$saved.managed"
        continue
    fi
    $linked && continue
    [[ -d $source_dir ]] || { echo "Missing $source_dir" >&2; exit 1; }
    if [[ -e $saved || -L $saved || -e $saved.managed ]]; then
        echo "Restore pending backup for $app first" >&2
        exit 1
    fi
    echo "Link $path -> $source_dir (backup existing path in $backup)"
    [[ $action == --install ]] || continue
    mkdir -p -m 700 "$backup"
    if [[ -e $path || -L $path ]]; then mv -T -- "$path" "$saved"; fi
    touch "$saved.managed"
    ln -sT -- "$source_dir" "$path"
done
