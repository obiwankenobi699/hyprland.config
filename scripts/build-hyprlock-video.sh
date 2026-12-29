#!/usr/bin/env bash
set -euo pipefail

source_dir=$(mktemp -d)
trap 'rm -rf -- "$source_dir"' EXIT
git clone --depth 1 --branch v0.9.8 https://github.com/hyprwm/hyprlock.git "$source_dir"
[[ $(git -C "$source_dir" rev-parse HEAD) == 67fcb792c0ba89ded31d3b0685e4a5723cb7046f ]]
git -C "$source_dir" apply "$(realpath "$(dirname "$0")/hyprlock-video.patch")"
cmake -S "$source_dir" -B "$source_dir/build" -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build "$source_dir/build" -j4
install -Dm755 "$source_dir/build/hyprlock" "$HOME/.local/lib/hyprlock-video/hyprlock"
