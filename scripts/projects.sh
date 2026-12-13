#!/usr/bin/env bash
# Shared project roots for the dashboard and tmux picker.
set -u
discover() {
    local root
    for root in "$HOME"/{Main,Rice,PycharmProjects,Projects,.config}; do
        [[ -d $root ]] || continue
        find "$root" -maxdepth 3 -name .git \( -type d -o -type f \) -prune -printf '%h\n' 2>/dev/null
    done
    find "$HOME" -maxdepth 2 -name .git \( -type d -o -type f \) -not -path "$HOME/.*" -prune -printf '%h\n' 2>/dev/null
    printf '%s\n' "$HOME/.config/hypr"
}
projects() {
    discover | awk 'NF && !seen[$0]++'
}
if [[ ${1:-} != --details ]]; then
    projects
    exit
fi

# Keep status checks local and avoid refreshing each repository's index on disk.
projects | while IFS= read -r repo; do
    [[ -d $repo ]] || continue
    if status=$(timeout 3 git --no-optional-locks -C "$repo" status --porcelain=v1 --branch 2>/dev/null); then
        branch=${status%%$'\n'*}
        branch=${branch#\#\# }
        state=clean
        [[ $status == *$'\n'* ]] && state=modified
    else
        branch="status unavailable"
        state=unknown
    fi
    jq -cn --arg path "$repo" --arg info "$branch · $state" '{path:$path, info:$info}'
done | jq -s .
