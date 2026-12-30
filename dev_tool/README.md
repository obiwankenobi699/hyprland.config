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
Only the native systemd unit and loopback API are used.

## Cockpit

Alt+Space → Dev tools toggles project MCP choices. A star means selected for
the next launch. Only the user starts and stops native SonarQube. Closing a
session leaves it running. ZAP stays manual. k6 and Semgrep are on-demand
adapters. Selecting one authorizes its launch with the client.

Use `dev-agent status` or the dashboard (37+ columns) to see separate service
and MCP states. Pending means selected without a live adapter. Blocked means
a prerequisite is missing. Connected means a local adapter in this project
completed MCP tool discovery and its relay is still open. This can include
another session. Hosted CodeRabbit authentication must be checked in the client.
The relay stores only a status word under the project state directory.

If SonarQube is stopped, start it in Dev tools and reconnect the adapter in
the client if supported. Launch a fresh client after installing a missing
tool or changing selections. Turning a selection off affects future launches.
Close existing clients to disconnect. The menu and agent instructions govern
this workflow. Enforce separate OS permissions for agents with shell access.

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

## Playwright

In the cockpit open Alt+Space → Dev tools → Install Playwright MCP and
confirm the npm install. This installs Microsoft's adapter under
`~/.local/share/dev_tool/playwright-mcp`. It requires Node.js, npm and
Google Chrome on this desktop. Select `playwright` in the same menu and
launch a fresh Codex, Claude Code or OpenCode session for the project.

Ask the agent to use `dev_playwright` to open your local app and show
browser console errors. The first browser action opens a visible Chrome
window with an isolated profile. Close the client to end the session.
Your regular Chrome tabs and saved logins stay separate.

## Skills

Alt+Space → Skills or `dev-agent skills` searches the bundled GitHub
catalog or previews local instructions. In tmux you can insert a reference
without submitting it. Enable `skills` in Dev tools for the GitHub adapter.
Use `local` for the previous filesystem adapter (requires python-yaml).
Existing profiles that selected `skills` now select the GitHub catalog.

Install the adapter privately with Node.js and npm. The catalog comes with
the package. Review and install a newer version to update that snapshot.

    npm install --prefix ~/.local/share/dev_tool/skills-mcp --ignore-scripts --save-exact @gengirish/skills-mcp@1.0.0
    dev-agent codex --tools skills,local

The [upstream server](https://github.com/gengirish/skills-mcp) provides
search_skills, recommend_skills, get_skill, list_domains, list_repos,
catalog_stats and install_skill. Searches run locally. Retrieving instructions
and installing use GitHub. Review the source and license first. The relay
requires a KDialog confirmation for each install and only allows the current
client's default destination. Missing KDialog or a timeout denies installation.

Run `/usr/bin/python3 -B dev_tool/test_mcp.py -v` from the repository root.
