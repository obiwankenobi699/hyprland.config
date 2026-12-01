#!/usr/bin/env bash
# Mission Control — command palette for the Claude/Codex cockpit.
# Launched from a tmux popup (Alt+Space), so it stays in the same terminal:
# no wofi, no new window. Actions run in the popup; prompt recall is typed
# straight into the active agent pane.
#
#   bind -n M-Space display-popup -E ... cc-mission.sh   (set by cc-tmux.sh)

log="$HOME/.claude/activity.log"
prompts="$HOME/.claude/prompts.log"
metrics="$HOME/.claude/metrics.json"
tasks="$HOME/.claude/tasks.md"
agent=$(tmux show-options -qv @cockpit_agent 2>/dev/null)
[ "$agent" = codex ] || agent=claude
if [ "$agent" = codex ]; then tasks="$HOME/.codex/tasks.md"; fi

# The agent pane is recorded by cc-tmux.sh as a session environment variable.
cp=$(tmux show-environment AGENT_PANE 2>/dev/null | sed -n 's/^AGENT_PANE=//p')
[ -n "$cp" ] || cp=$(tmux show-environment CLAUDE_PANE 2>/dev/null | sed -n 's/^CLAUDE_PANE=//p')

# repo: cwd if git, else repo of last-edited file, else hypr
resolve_repo() {
    local r last
    r=$(tmux show-options -qv @cockpit_project 2>/dev/null)
    [ -d "$r" ] && { printf '%s' "$r"; return; }
    r=$(git -C "$PWD" rev-parse --show-toplevel 2>/dev/null) && { printf '%s' "$r"; return; }
    last=$(grep -P '\t(Edit|MultiEdit|Write|NotebookEdit)\t' "$log" 2>/dev/null | tail -1 | cut -f3)
    last="${last/#\~/$HOME}"
    [ -n "$last" ] && r=$(git -C "$(dirname "$last")" rev-parse --show-toplevel 2>/dev/null) \
        && { printf '%s' "$r"; return; }
    printf '%s' "$HOME/.config/hypr"
}
repo=$(resolve_repo)

FZF=(fzf --height=100% --reverse --border --prompt='mission ❯ ' --pointer='▶')

choices=("󰈍  Review changes (AI queue)" "󰊢  Git diff (lazygit)")
if [ "$agent" = claude ]; then
    choices+=("󱎫  Recall a prompt → Claude" "󱖫  Token / cost usage")
fi
choices+=("󰈞  Open a file (fzf)" "  Add task" "󰄬  Toggle task" "󰷈  Recent files" "󰜉  Reload Hyprland")
choice=$(printf '%s\n' "${choices[@]}" | "${FZF[@]}")

case "$choice" in
    *"Review changes"*)
        exec "$HOME/.config/hypr/scripts/cc-review.sh" "$agent" ;;

    *"Git diff"*)
        cd "$repo" && exec lazygit ;;

    *"Recall a prompt"*)
        [ -s "$prompts" ] || { echo "no prompt history yet"; sleep 1; exit 0; }
        sel=$(tac "$prompts" | cut -f2- | awk 'length && !seen[$0]++' \
              | "${FZF[@]}" --prompt='recall ❯ ')
        if [ -n "$sel" ] && [ -n "$cp" ]; then
            tmux send-keys -t "$cp" -l "$sel"   # typed, not submitted — review then Enter
        fi ;;

    *"Open a file"*)
        if command -v rg >/dev/null; then list=(rg --files "$repo"); else list=(find "$repo" -type f); fi
        f=$("${list[@]}" 2>/dev/null | "${FZF[@]}" --prompt='open ❯ ')
        [ -n "$f" ] && exec "${EDITOR:-nvim}" "$f" ;;

    *"Token / cost usage"*)
        if [ -s "$metrics" ]; then
            jq -r '"  model   \(.model)\n  cost    $\(.cost)\n  +lines  \(.add)\n  -lines  \(.rem)\n  context \(.ctx)%\n  tokens  \(.toks)"' "$metrics"
        else echo "  no metrics yet (statusline writes them)"; fi
        echo; read -rp "  [enter to close] " _ ;;

    *"Add task"*)
        read -rp "  new task: " t
        mkdir -p "$(dirname "$tasks")"
        [ -n "$t" ] && printf -- '- [ ] %s\n' "$t" >> "$tasks" && echo "  added." && sleep 0.4 ;;

    *"Toggle task"*)
        [ -s "$tasks" ] || { echo "no tasks yet"; sleep 1; exit 0; }
        pick=$(grep -nE '^- \[[ xX]\]' "$tasks" | "${FZF[@]}" --prompt='toggle ❯ ')
        ln=${pick%%:*}
        if [ -n "$ln" ]; then
            cur=$(sed -n "${ln}p" "$tasks")
            if [[ $cur == '- [ ]'* ]]; then new="- [x]${cur:5}"; else new="- [ ]${cur:5}"; fi
            awk -v n="$ln" -v r="$new" 'NR==n{print r; next} {print}' "$tasks" > "$tasks.tmp" \
                && mv "$tasks.tmp" "$tasks"
        fi ;;

    *"Recent files"*)
        if [ "$agent" = codex ]; then
            f=$(git -C "$repo" status --porcelain -uall | sed 's/^...//; s/.* -> //' | "${FZF[@]}" --prompt='recent ❯ ')
            [ -n "$f" ] && f="$repo/$f"
        else
            f=$(grep -P '\t(Edit|MultiEdit|Write|NotebookEdit)\t' "$log" 2>/dev/null \
                | cut -f3 | awk 'NF && !seen[$0]++' | tac | "${FZF[@]}" --prompt='recent ❯ ')
        fi
        f="${f/#\~/$HOME}"
        [ -n "$f" ] && [ -f "$f" ] && exec "${EDITOR:-nvim}" "$f" ;;

    *"Reload Hyprland"*)
        hyprctl reload && notify-send "󰚩 Cockpit" "Hyprland reloaded." ;;
esac
