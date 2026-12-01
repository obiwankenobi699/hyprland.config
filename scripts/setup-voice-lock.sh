#!/usr/bin/env bash
# Install the repository-owned voice-lock user service.

set -eu

repo_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"

missing=""
for command in canberra-gtk-play hyprctl jq pocketsphinx pw-record; do
    if ! command -v "$command" >/dev/null 2>&1; then
        missing="$missing $command"
    fi
done

if [ -n "$missing" ]; then
    printf 'Missing commands:%s\n' "$missing" >&2
    printf 'Install PocketSphinx from the AUR; pw-record is provided by pipewire-audio.\n' >&2
    printf 'Example: yay -S pocketsphinx\n' >&2
    exit 1
fi

mkdir -p "$unit_dir"
ln -sfn "$repo_dir/systemd/user/voice-lock.service" "$unit_dir/voice-lock.service"

systemctl --user daemon-reload
systemctl --user enable --now voice-lock.service

printf 'voice-lock.service installed and started\n'
