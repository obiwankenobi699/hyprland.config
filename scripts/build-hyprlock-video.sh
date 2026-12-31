#!/usr/bin/env bash
set -euo pipefail

dest="$HOME/.local/lib/hyprlock-video"
patch=$(realpath "$(dirname "$0")/hyprlock-video.patch")
version='Hyprlock version v0.9.8'
if [[ $(/usr/bin/hyprlock --version 2>&1) != "$version" ]]; then
    echo "Unsupported system Hyprlock. Review the video patch before upgrading." >&2
    exit 1
fi
mkdir -p "$dest"
exec 9>"$dest/build.lock"
flock -n 9 || exit 1
if [[ ${1:-} == --if-needed && "$dest/hyprlock" -nt /usr/bin/hyprlock &&
      "$dest/hyprlock" -nt "$patch" && $("$dest/hyprlock" --version 2>&1) == "$version" ]]; then
    echo "Video Hyprlock is current."
    exit 0
fi

# Stage on the same filesystem so the launcher never sees a partial binary.
source_dir=$(mktemp -d "$dest/build.XXXXXXXX")
trap 'rm -rf -- "$source_dir"' EXIT
git clone --depth 1 --branch v0.9.8 https://github.com/hyprwm/hyprlock.git "$source_dir"
[[ $(git -C "$source_dir" rev-parse HEAD) == 67fcb792c0ba89ded31d3b0685e4a5723cb7046f ]]
git -C "$source_dir" apply "$patch"
cmake -S "$source_dir" -B "$source_dir/build" -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build "$source_dir/build" -j4
[[ $("$source_dir/build/hyprlock" --version 2>&1) == "$version" ]]
mv -fT "$source_dir/build/hyprlock" "$dest/hyprlock"
