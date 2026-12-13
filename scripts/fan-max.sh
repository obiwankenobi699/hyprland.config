#!/usr/bin/env bash
source "$(dirname "$0")/fan-state.sh" || exit 1
trap 'pkill -RTMIN+9 waybar 2>/dev/null || true' EXIT

fail() {
    notify-send -u critical "Fan" "$1" 2>/dev/null || echo "$1" >&2
    exit 1
}

exec 9>"${XDG_RUNTIME_DIR:?}/hypr-fan.lock" || exit 1
flock -n 9 || exit 1
systemctl is-active --quiet nbfc_service || fail "nbfc_service is not running"
current=$(fan_state) || fail "Cannot read both fans. No changes made."
target=auto
args=(-a)
if [[ $current == auto ]]; then
    target=max
    args=(-s 100)
fi

failed=()
for index in 0 1; do
    nbfc set -f "$index" "${args[@]}" || failed+=("$index")
done
actual=$(fan_state) || actual=unknown
if (( ${#failed[@]} )); then
    fail "Failed on fan index ${failed[*]}. Current control: $actual"
fi
[[ $actual == "$target" ]] || fail "Requested $target, observed $actual. Check both fans."
notify-send -t 3000 "Fan" "Both fans set to $target" || true
