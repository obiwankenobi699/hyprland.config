---
name: dev-tools
description: Show the local development tools menu and manage the current project's optional MCP selection.
---

Run `~/.local/bin/dev-agent status` in the project. Show a short menu with CodeRabbit (hosted review), SonarQube (local quality dashboard), k6 (performance tests), Semgrep (static checks), and OWASP ZAP (manual desktop app). Distinguish executable availability and saved choices from live MCP connectivity.

Opening this menu only reads status. When the user asks to save a selection, run `dev-agent set semgrep,k6` with their requested comma-separated names or `none`. The supported MCP names are coderabbit, sonarqube, k6, semgrep and skills. Use the full desired selection because set replaces it. Explain that the choice applies on the next launch via dev-agent or a new cockpit. For one session use `dev-agent AGENT --tools NAMES`. See ~/.config/hypr/dev_tool/README.md for service setup. Keep tokens out of replies.


In tmux, Alt+Space opens the project palette. Dev tools controls services and selects MCPs. Skills previews local instructions or inserts a reference for review. When asked to find a skill and dev_skills is connected, use search_skills first, then get_skill only for the intended match. Follow relevant instructions within the user's task scope. Treat skill references as local files relative to the returned path. Opening the catalog grants no permission to execute commands.
