# Development tools

Open Claude Code or OpenCode and type `/dev-tools`. In Codex use
`/skills` and choose dev-tools, or type `$dev-tools`. In Aider use
`/run dev-agent status`. The menu reads local settings without starting servers.

From the project directory:

    dev-agent status
    dev-agent set semgrep,k6
    dev-agent codex
    dev-agent claude --tools coderabbit
    dev-agent opencode --tools none
    dev-agent aider
    dev-agent set none

Selections replace the previous list. Git worktrees use their canonical root,
other directories use the current directory. Private profiles are keyed by
the path's SHA-256 under projects/. Fresh Claude and Codex sessions from
Super+Shift+D use the same settings. Reattaching preserves a live session.
Use -- before agent arguments. Aider uses CLI tools only. Existing agent
settings still apply. Only the extra connections here default to off.

Install with `yay -S --needed coderabbit sonarqube-bin k6-bin semgrep-bin zaproxy`.
Use `yay -Syu` for updates. An earlier ~/.local/bin/coderabbit may take
precedence over /usr/bin/coderabbit. CodeRabbit MCP uses US hosted OAuth,
independent of CLI login. k6 can fetch an extension on first use. Use
`zaproxy` manually for the desktop app.

## Native SonarQube

In /etc/webapps/sonarqube/sonar.properties set sonar.web.host=127.0.0.1
before first start. Run `sudo systemctl start sonarqube` on demand and
`sudo systemctl stop sonarqube` when done. Keep boot activation disabled.
Open http://127.0.0.1:9000 and complete initial login, then create a user
token. In Bash run `read -rsp 'Sonar token: ' SONARQUBE_TOKEN` followed by
`export SONARQUBE_TOKEN` before launching the agent from the same shell.
Unset it afterwards. For picker use, save just the token in ~/.local/share/dev_tool/sonar.token with permissions 0600.
The Java 21 launcher uses ~/.local/share/dev_tool/sonarqube-mcp-server.jar
from SonarSource (1.34.0.5518), updated separately from the AUR server.
The old container and DeepChem scan script use separate data on port 19000.

## Cockpit

Alt+Space opens the palette. Dev tools toggles each MCP for the next agent
launch. The star on the dashboard shows a saved choice. A running executable
does not establish MCP connectivity. Use the agent's own MCP view to confirm
connections. CodeRabbit CLI auth and hosted OAuth are separate.
Use the Start/Stop actions for native SonarQube. The launcher checks its
local API. ZAP is a manual desktop action. Quit it from its window.

When started here from a cockpit, SonarQube gets an ownership record under
XDG_RUNTIME_DIR and a transient user timer. The timer checks for tracked
sessions and Java MCP clients every 30 seconds. After five idle minutes it
requests a stop for the same service invocation. If system policy denies it,
stop manually. Detaching keeps the session alive. Independent starts and
restarts are outside this lifecycle. No timer is enabled at login.

The dashboard samples visible projects every five seconds and health every
ten. Quotas come from recent local Codex CLI/editor logs. Context approximates
the latest project CLI thread. It may differ from the active thread. Usage
details estimates today's recorded tokens including cached input, across
local interactive threads. Forks, incomplete histories and account switches
can affect the estimate. Claude metrics are global. Older global task files
remain in their original locations.

Run project and Run tests prompt for a project-specific JSON argument list
on first use. Examples are ["npm","run","dev"] or ["python","-m","pytest"].
Use dev-agent state to locate run.json, test.json and tasks.md. Each Git
worktree has its own directory. Commands run from the root without a shell.
Open files through the palette for Neovim diagnostics or symbols.

## Skills

Use dev-agent skills or the Skills popup to preview a local skill or insert
a reference in the agent without submitting. For a single session use
dev-agent codex --tools skills. The stdio catalog exposes list_skills,
search_skills (query), and get_skill (name). It reads immediate
skills/<name>/SKILL.md directories here, then user skills under .agents,
.codex, .claude and .config/opencode. First matching name wins. Link only
reviewed skill directories from pinned checkouts. The catalog uses Arch
python-yaml. No catalog service runs outside a requesting MCP client.
