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

Both `set` and `--tools` replace the global selection across all managed
projects for this Linux user. Selections live in
`$XDG_RUNTIME_DIR/cc-cockpit/tools.json` (normally under `/run/user/$UID`).
They survive closing Kitty, reattaching tmux and suspend. A reboot or removal
of the user runtime directory clears them. Old project profiles are ignored.
Tasks and run commands remain project-specific. Use -- before agent arguments.
Aider uses CLI tools only. Independently configured MCP servers are unaffected.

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

Alt+Space → Dev tools toggles global MCP switches. A checked box means
enabled for every managed agent, including detached sessions in other projects.
Only enable tools you want available in all those workspaces. All MCP off
clears the switches. Missing tools need installation before enabling them.

Launch through dev-agent or Super+Shift+D. Restart each pre-update client once
to load the live controls. The confirmed Restart this agent menu action ends
the current conversation process and launches a fresh agent in the same pane.
It leaves the other panes intact. Finish any work in progress first.

Each client keeps a separate stdio relay for each local adapter. An idle relay
advertises an empty tool list. Enabling a switch starts the adapter for each
client with its own working directory and browser state. Disabling it stops
those adapters, interrupts pending calls and rejects cached calls. Relays
check switches every half second and notify clients when the tool list changes.
Closing a client releases its own adapters. A client that caches an old list
may need a reconnect or a confirmed restart.

CodeRabbit uses client-managed hosted OAuth. Restart each client after changing
its switch in either direction. The cockpit cannot verify hosted login or
disconnect a running hosted connection. Native SonarQube is a shared service.
Start it manually before enabling its MCP adapter and stop it separately when
finished. ZAP is manual.

The menu checkboxes show global choices. Available and Not available describe
installation. On and Off describe the project connection. Dots show a pending
connection. A red Failed means setup or connection needs attention.
If an unchecked tool remains On, restart any pre-update clients. CodeRabbit
shows CLI availability and the configured switch because hosted OAuth status
is private to the client. ZAP shows whether the desktop app is open.

Use `dev-agent status` for separate switch, installation and connection details.
An open picker refreshes when switches or connection states change. The
dashboard reads switches on each frame.

Quotas come from recent local Codex CLI/editor logs. Context approximates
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
Google Chrome on this desktop. Select `playwright` in the same menu.

Ask the agent to use `dev_playwright` to open your local app and show
browser console errors. The first browser action opens a visible Chrome
window with an isolated profile. Close the client to end the session.
Your regular Chrome tabs and saved logins stay separate.

## Skills

Alt+Space → Skills or `dev-agent skills` searches the bundled GitHub
catalog or previews local instructions. In tmux you can insert a reference
without submitting it. Enable `skills` in Dev tools for the GitHub adapter.
Use `local` for the previous filesystem adapter (requires python-yaml).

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
