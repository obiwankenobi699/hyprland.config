#!/usr/bin/env bash
# Link the editable agent configuration in this repository to its CLI locations.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd -P)
action=${1:---dry-run}
case "$action" in
    --dry-run|--install) ;;
    *) printf 'Usage: %s [--dry-run|--install]\n' "$0" >&2; exit 2 ;;
esac

destinations=(
    "$HOME/.codex/config.toml"
    "$HOME/.codex/AGENTS.md"
    "$HOME/.codex/rules/guardrails.rules"
    "$HOME/.claude/settings.json"
    "$HOME/.claude/CLAUDE.md"
    "$HOME/.claude-cursed/settings.json"
    "$HOME/.claude-cursed/themes/hex.json"
    "$HOME/.claude-cursed/CLAUDE.md"
    "$HOME/.local/bin/claude-cursed"
)
sources=(
    "$root/codex/config.toml"
    "$root/agents/global.md"
    "$root/codex/rules/guardrails.rules"
    "$root/claude/settings.json"
    "$root/agents/global.md"
    "$root/claude-cursed/settings.json"
    "$root/claude-cursed/themes/hex.json"
    "$root/agents/global.md"
    "$root/scripts/claude-cursed"
)

backup_dir=""
for i in "${!destinations[@]}"; do
    dest=${destinations[$i]}
    source_file=${sources[$i]}
    [ -f "$source_file" ] || { printf 'Missing source: %s\n' "$source_file" >&2; exit 1; }
    if [ -L "$dest" ] && [ "$(readlink -- "$dest")" = "$source_file" ]; then
        continue
    fi
    printf 'Link %s -> %s\n' "$dest" "$source_file"
    [ "$action" = --install ] || continue
    mkdir -p "$(dirname "$dest")"
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        if [ -z "$backup_dir" ]; then
            mkdir -p "$HOME/.local/state/hypr-agent-config-backups"
            backup_dir=$(mktemp -d "$HOME/.local/state/hypr-agent-config-backups/run-XXXXXXXX")
        fi
        mv -- "$dest" "$backup_dir/$(printf '%s' "$dest" | tr / _)"
    fi
    ln -s -- "$source_file" "$dest"
done
if [ -n "$backup_dir" ]; then printf 'Backups: %s\n' "$backup_dir"; fi
