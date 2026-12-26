#!/usr/bin/env bash
# Transient collectors keep the idle panel small, including detached sessions.
agent=${1:-claude}
case "$agent" in claude|claude-cursed|codex) ;; *) exit 2 ;; esac
base=$(dirname "$(realpath "$0")")/../dev_tool
shopt -s checkwinsize
# Keep dashboard frames out of tmux scrollback, including during pane splits.
printf '\033[?1049h\033[?7l\033[?25l\033[2J\033[H'
trap 'printf "\033[?25h\033[?7h\033[?1049l"' EXIT
trap 'exit 0' HUP INT TERM
trap 'printf "\033[2J\033[H"' WINCH
if [[ -n ${TMUX_PANE:-} ]]; then
    # Wake on reattachment, including a switch from another tmux session.
    channel="cockpit-wake-${TMUX_PANE#%}"
    for event in client-attached client-session-changed; do
        tmux set-hook -t "$TMUX_PANE" "$event[712]" "wait-for -S $channel"
    done
fi
while true; do
    if [[ -n ${TMUX_PANE:-} ]]; then
        read -r attached active cols rows < <(tmux display-message -p -t "$TMUX_PANE" '#{session_attached} #{window_active} #{pane_width} #{pane_height}') || exit
        if (( !attached )); then
            tmux wait-for "$channel" || exit
            continue
        fi
        if (( !active )); then
            sleep 5
            continue
        fi
    else
        cols=${COLUMNS:-42}
        rows=${LINES:-32}
    fi
    /usr/bin/python3 -B "$base/dashboard.py" "$agent" "$cols" "$rows" --animate
    if [[ $agent == claude* ]]; then
        sleep .25
        continue
    fi
    read -rsn1 -t 0.5 || [[ $? -gt 128 ]] || sleep 0.5
done
