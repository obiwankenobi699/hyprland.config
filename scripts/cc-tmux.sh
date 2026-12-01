#!/usr/bin/env bash
# cc-tmux.sh — Claude/Codex cockpit tmux layout, per project.
#
#   ┌────────────────────┬────────────┐
#   │  AI agent         │ cockpit    │   left  = conversation (~68%)
#   │  ~68%              │ dashboard  │   right = live STATE + shell
#   │                    ├────────────┤
#   │                    │ shell      │   lazygit → prefix + g  (popup)
#   └────────────────────┴────────────┘   palette → Alt+Space   (popup)
#
# Picks an agent and project with fzf (fallback: numbered menus), then
# re-attaches if that agent/project session already exists. Bound to
# SUPER+SHIFT+D (opens in a fresh kitty).

SCRIPTS="$HOME/.config/hypr/scripts"

agent=${1:-}
if [ -z "$agent" ]; then
    if command -v fzf >/dev/null 2>&1; then
        agent=$(printf '%s\n' claude codex | fzf --prompt='agent ❯ ' --height=40% --reverse --border) || exit 0
    else
        select agent in claude codex; do break; done
    fi
fi
case "$agent" in
    claude|codex) ;;
    *) echo "choose claude or codex"; exit 1 ;;
esac
command -v "$agent" >/dev/null 2>&1 || { echo "$agent is not installed"; exit 1; }

# ── where to look for git projects (edit to taste) ──
ROOTS=("$HOME/Main" "$HOME/Rice" "$HOME/PycharmProjects" "$HOME/.config")

# collect git repos: deep scan of the roots + shallow scan of ~ for top-level
# repos (skipping hidden dirs), plus the hypr config itself
mapfile -t projects < <(
    for r in "${ROOTS[@]}"; do
        [ -d "$r" ] && find "$r" -maxdepth 3 -name .git \( -type d -o -type f \) -prune 2>/dev/null \
            | sed 's,/\.git$,,'
    done
    find "$HOME" -maxdepth 2 -name .git \( -type d -o -type f \) -not -path "$HOME/.*" -prune 2>/dev/null \
        | sed 's,/\.git$,,'
    printf '%s\n' "$HOME/.config/hypr"
)
# de-dupe, keep order
mapfile -t projects < <(printf '%s\n' "${projects[@]}" | awk 'NF && !seen[$0]++')

# ── pick one (or type a custom path) ──
if command -v fzf >/dev/null 2>&1; then
    # --print-query: line 1 = whatever you typed, line 2 = the highlighted match.
    # Prefer a real match; otherwise fall back to the typed path → custom dirs work.
    picker_status=0
    out=$(printf '%s\n' "${projects[@]}" | sed "s,$HOME,~," \
        | fzf --print-query --prompt='project (type a path for custom) ❯ ' \
              --height=40% --reverse --border) || picker_status=$?
    # Status 1 can still contain a typed custom path; 130 means cancelled.
    case "$picker_status" in 0|1) ;; *) exit 0 ;; esac
    query=$(printf '%s\n' "$out" | sed -n 1p)
    pick=$(printf '%s\n' "$out" | sed -n 2p)
    proj="${pick:-$query}"
    proj="${proj/#\~/$HOME}"
else
    echo "Select a project (last option = custom path):"
    select p in "${projects[@]}" "↳ custom path…"; do
        if [ "$p" = "↳ custom path…" ]; then
            read -rp "Path: " proj; proj="${proj/#\~/$HOME}"
        else
            proj="$p"
        fi
        break
    done
fi
[ -z "$proj" ]   && { echo "no project chosen"; exit 1; }
[ -d "$proj" ]   || { echo "not a directory: $proj"; exit 1; }

# Canonical identity keeps same-named repositories and worktrees independent.
proj=$(realpath -e -- "$proj") || exit 1
project_label=$(basename "$proj" | tr -c 'a-zA-Z0-9_' '_')
project_hash=$(printf '%s' "$proj" | sha256sum)
name="${project_label}-${project_hash:0:12}"
if [ "$agent" = codex ]; then name="codex-$name"; fi

# Reuse an old basename session only when its project and running agent match.
# Do not rename or kill existing sessions, which may have attached clients.
if ! tmux has-session -t "=$name" 2>/dev/null; then
    legacy_path=$(tmux show-options -qv -t "$project_label" @cockpit_project 2>/dev/null)
    if [ -z "$legacy_path" ]; then
        legacy_path=$(tmux display-message -p -t "=$project_label:dev" '#{pane_current_path}' 2>/dev/null)
    fi
    legacy_agent=$(tmux display-message -p -t "=$project_label:dev.1" '#{pane_current_command}' 2>/dev/null)
    if [ "$legacy_agent" = "$agent" ] && [ -n "$legacy_path" ] &&
        [ "$(realpath -e -- "$legacy_path" 2>/dev/null)" = "$proj" ]; then
        name=$project_label
    fi
fi

attach() {
    if [ -n "$TMUX" ]; then
        tmux switch-client -t "$name"
    else
        tmux attach -t "$name"
    fi
}

# Restore the existing agent conversation when its three-pane window survives.
# A restored monitor can be a plain shell; restart only that dedicated pane.
window=dev
if tmux has-session -t "$name" 2>/dev/null; then
    complete_window=""
    while read -r candidate pane_count; do
        case "$candidate" in
            dev|codex|cockpit|cockpit-[0-9]*) ;;
            *) continue ;;
        esac

        [ "$pane_count" -eq 3 ] || continue
        mapfile -t pane_ids < <(tmux list-panes -t "$name:$candidate" -F '#{pane_id}')
        [ "${#pane_ids[@]}" -eq 3 ] || continue
        main_pane=${pane_ids[0]}
        monitor_pane=${pane_ids[1]}
        main_command=$(tmux display-message -p -t "$main_pane" '#{pane_current_command}')
        [ "$main_command" = "$agent" ] || continue
        [ "$(tmux display-message -p -t "$main_pane" '#{pane_dead}')" = 0 ] || continue

        monitor_command=$(tmux display-message -p -t "$monitor_pane" '#{pane_start_command}')
        monitor_dead=$(tmux display-message -p -t "$monitor_pane" '#{pane_dead}')
        if [ "$monitor_dead" = 1 ] || [[ "$monitor_command" != *cc-monitor.sh* ]]; then
            tmux respawn-pane -k -t "$monitor_pane" -c "$proj" "$SCRIPTS/cc-monitor.sh $agent"
        fi
        tmux set-option -t "$name" @cockpit_project "$proj"
        tmux set-option -t "$name" @cockpit_agent "$agent"
        tmux set-environment -t "$name" AGENT_PANE "$main_pane"
        if [ "$agent" = claude ]; then tmux set-environment -t "$name" CLAUDE_PANE "$main_pane"; fi
        complete_window=$candidate
        break
    done < <(tmux list-windows -t "$name" -F '#{window_name} #{window_panes}')

    if [ -n "$complete_window" ]; then
        tmux select-window -t "$name:$complete_window"
        attach
        exit 0
    fi

    window=cockpit
    suffix=1
    while tmux list-windows -t "$name" -F '#{window_name}' | grep -Fxq "$window"; do
        window="cockpit-$suffix"
        suffix=$((suffix + 1))
    done
fi

# ── build the cockpit ──
# CC_COCKPIT=1 → panes' .bashrc skips fastfetch (stays in the startup path for
# normal terminals only). -e sets it for the very first pane too.
if tmux has-session -t "$name" 2>/dev/null; then
    agent_pane=$(tmux new-window -d -t "$name:" -n "$window" -c "$proj" -e CC_COCKPIT=1 -P -F '#{pane_id}' "$agent")
else
    agent_pane=$(tmux new-session -d -s "$name" -c "$proj" -n "$window" -e CC_COCKPIT=1 -P -F '#{pane_id}' "$agent")
fi
tmux set-option -w -t "$name:$window" remain-on-exit on
tmux set-option -t "$name" @cockpit_project "$proj"
tmux set-option -t "$name" @cockpit_agent "$agent"

# Capture pane IDs rather than assuming numeric indexes. The active tmux
# configuration uses pane-base-index 1, and pane IDs remain stable as splits
# are created.
# Agent (left, ~68%) runs as the pane's startup command.

# Record the active agent pane for Mission Control prompt recall.
tmux set-environment -t "$name" AGENT_PANE "$agent_pane"
if [ "$agent" = claude ]; then tmux set-environment -t "$name" CLAUDE_PANE "$agent_pane"; fi

# STATE dashboard (right column, ~32% wide, top ~55%)
cockpit_pane=$(tmux split-window -h -l 32% -t "$agent_pane" -c "$proj" -P -F '#{pane_id}' "$SCRIPTS/cc-monitor.sh $agent")

# shell (right column, bottom ~45%) — lazygit is now prefix+g popup
shell_pane=$(tmux split-window -v -l 45% -t "$cockpit_pane" -c "$proj" -e CC_COCKPIT=1 -P -F '#{pane_id}')

# labeled pane headers (shown by pane-border-status — clear separation)
tmux select-pane -t "$agent_pane" -T " 󰚩 $agent "
tmux select-pane -t "$cockpit_pane" -T " 󰕮 cockpit "
tmux select-pane -t "$shell_pane" -T "  shell "

tmux select-window -t "$name:$window"
tmux select-pane -t "$agent_pane"
attach
