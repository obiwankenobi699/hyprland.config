#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
for file in scripts/*.sh quickshell/modules/overview/toggle.sh; do bash -n "$file"; done
for file in hyprland.lua init.lua scripts/*.lua nvim/lua/mappings.lua config/*.lua nvim/lua/cheatsheet/hyprland.lua; do luac -p "$file"; done
lua scripts/shortcuts.lua --check
jq empty waybar/config
(cd diagnosticsd && /usr/bin/python3 -m unittest discover -s tests)
if command -v shellcheck >/dev/null; then
    shellcheck -S error scripts/*.sh
else
    echo "Skipped ShellCheck (unavailable)"
fi
if [[ -x /usr/lib/qt6/bin/qmllint ]]; then
    /usr/lib/qt6/bin/qmllint quickshell/modules/dashboard/*.qml
else
    echo "Skipped qmllint (unavailable)"
fi
git diff --check
