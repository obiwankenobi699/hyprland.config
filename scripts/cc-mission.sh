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

agent=$(tmux show-options -qv @cockpit_agent 2>/dev/null)
case "$agent" in codex|claude|claude-cursed) ;; *) agent=claude ;; esac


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
cd "$repo" || exit 1
dev="$HOME/.config/hypr/dev_tool"
export AGENT_PANE="$cp"
state=$("$dev/dev-agent" state) || exit 1
tasks="$state/tasks.md"

FZF=(fzf --height=100% --reverse --border --prompt='mission ❯ ' --pointer='▶')

choices=("Tools    Dev tools" "Tools    Skills" "Agent    Usage details"
         "Files    Open a file" "Files    Search project" "Files    Recent files" "Files    Explorer"
         "Code     Diagnostics" "Code     Symbols" "Code     Run project" "Code     Run tests"
         "Git      Review changes (AI queue)" "Git      Git diff (lazygit)"
         "Tasks    Add task" "Tasks    Toggle task")
[[ $agent == claude ]] && choices+=("Agent    Recall a prompt")
choices+=("System   Reload Hyprland" "Session  End session")
choice=$(printf '%s\n' "${choices[@]}" | "${FZF[@]}" --no-sort --border-label=" ${repo##*/} · $agent " \
    --color='border:239,prompt:214,pointer:214,hl:109,hl+:109' --header="Enter  Open    Esc  Back") || exit 0
choice=${choice:9}

case "$choice" in
    "Dev tools"|"Skills")
        action=menu
        [[ $choice == Skills ]] && action=skills
        "$dev/dev-agent" "$action" || read -rp "Enter to close " _ ;;
    "Usage details")
        if [[ $agent == claude-cursed ]]; then
            printf 'Model: %s\n' "$(claude-cursed model)"
            OLLAMA_HOST=127.0.0.1:11434 ollama ps
        else
            /usr/bin/python3 -B "$dev/dashboard.py" "$agent" "${COLUMNS:-60}" 30 --usage
            [[ $agent == codex ]] && echo "Latest local quotas. Context estimates use the latest CLI thread here."
        fi
        read -rp "Enter to close " _ ;;
    "Search project")
        read -rp "Search text: " query
        [[ -n $query ]] || exit 0
        pick=$(rg -n --no-heading --color never -F -- "$query" . | "${FZF[@]}") || exit 0
        file=${pick%%:*}
        rest=${pick#*:}
        line=${rest%%:*}
        [[ $line =~ ^[0-9]+$ && -f $file ]] && exec nvim "+$line" -- "$file" ;;
    "Explorer") exec yazi "$repo" ;;
    "Diagnostics"|"Symbols")
        file=$(rg --files | "${FZF[@]}" --prompt="file > ") || exit 0
        exec nvim "+Trouble ${choice,,} toggle" -- "$file" ;;
    "Run project"|"Run tests")
        action=run
        [[ $choice == "Run tests" ]] && action=test
        if [[ ! -e $state/$action.json ]]; then
            mkdir -p "$state"
            echo 'Enter a JSON command list, e.g. ["npm","test"]. Save and quit, then select again.'
            read -rp "Enter to configure (Ctrl+C cancels) " _
            exec nvim "$state/$action.json"
        fi
        "$dev/dev-agent" "$action"
        echo "Exit status $?"
        read -rp "Enter to close " _ ;;
    "End session")
        target=$(tmux display-message -p '#{session_id}')
        read -rp "End all tabs and jobs in $(tmux display-message -p '#S')? [y/N] " answer
        [[ $answer == [yY] && -n $target ]] && tmux kill-session -t "$target" ;;

    *"Review changes"*)
        if [[ $agent == claude-cursed ]]; then agent=codex; fi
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
        if [[ $agent == codex || $agent == claude-cursed ]]; then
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
