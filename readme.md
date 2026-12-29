# Hyprland rice

A keyboard-driven Wayland desktop for an HP Victus with Intel graphics and an NVIDIA RTX 3050.
Hyprland manages windows, Waybar keeps status visible, and Quickshell brings projects,
workspace controls and system diagnostics into one dashboard.

[Features](#desktop-features) · [Architecture](#system-architecture) · [Folder structure](#folder-structure) · [Optimizations](#optimizations) · [Installation](#installation) · [Keybindings](#keybindings) · [Troubleshooting](#troubleshooting) · [Maintenance](#maintenance)

## Desktop features

| Task | How it works |
| --- | --- |
| Launch an app | Open Wofi with **Super + R** or search apps, projects, actions and shortcuts in the **Super + D** dashboard. |
| Find clipboard history | Press **Super + V** to search recent text and images. **Alt + S** saves a selected clip to a numbered register; **Alt + 0–9** recalls one. |
| Organize windows | Swipe sideways with three fingers to change workspaces. Swipe up or press **Super + Tab** for the overview. Dialogs float and picture-in-picture stays pinned. |
| Start a workspace | Pick a [workspace profile](#workbench) to open development, research, monitoring, communication or focus tools together. |
| Resume a project | **Super + Shift + D** opens a project picker for Claude, claude-cursed or Codex. Each agent gets its own tmux session per project. **Alt + Space** opens the session command palette. |
| Monitor the laptop | Waybar shows power and fan state. The dashboard combines media controls, brightness, audio, health findings and up to 24 hours of metric history. |
| Change the desktop | **Super + Shift + T** or the OMEN key opens the Rofi theme picker. **Super + Shift + M** switches between standard and grayscale display modes. Waypaper manages wallpaper separately. |

## System architecture

[hyprland.lua](hyprland.lua) loads [init.lua](init.lua), which defines the default applications
and loads six Lua modules in order. The modules register settings, startup actions and bindings.
Hyprland runs the startup actions when the session starts.

```mermaid
flowchart TD
    Entry[hyprland.lua] --> Init[init.lua]
    Init --> Config[Environment, monitors, appearance and window rules]
    Config --> Start[Register startup handler]
    Start --> Keys[Register keybindings]
    Start -->|Session starts| Login[Launch desktop]
    Login --> Visual[awww, Waypaper and display mode]
    Login --> Panel[Waybar and Quickshell]
    Login --> Idle[hypridle]
    Login --> Units[systemd user services]
    Units --> Notify[SwayNC and battery timer]
    Units --> Daemon[diagnosticsd]
    Panel --> UI[Dashboard and workspace overview]
    Keys -->|Super + D| UI
    Daemon -->|Local HTTP API| UI
```

### How actions and data flow

- **Project launch.** The dashboard scans project directories when you select Projects.
  Choosing a repository and agent opens or resumes its tmux session. Session names include
  a path hash so repositories with the same folder name stay separate.
  After a reboot or tmux server restart, the picker starts one window with the agent,
  monitor and shell. Reopening a live project reuses its cockpit. If a previous
  session has no usable cockpit, the picker preserves it under a saved- name
  (Ctrl+B, then S) and starts a fresh one. Snapshot restoration is manual.
- **Diagnostics.** The Python daemon collects metrics, evaluates thresholds and stores history
  in SQLite. [DiagnosticsService.qml](quickshell/modules/dashboard/DiagnosticsService.qml)
  requests health, findings and uptime together from `127.0.0.1:17373/snapshot`.
  If the response is missing or stale, [sysinfo.sh](scripts/sysinfo.sh) supplies basic stats.
- **Notifications.** At login, Hyprland imports the Wayland display and desktop variables into
  the systemd user environment before starting SwayNC. D-Bus activation uses the same service.
- **Desktop portals.** [The routing file](xdg-desktop-portal/hyprland-portals.conf) sends
  screen sharing to Hyprland, file selection to GTK and remote input to `hypr-kdeconnect`
  for KDE Connect mouse and presentation controls.

## Folder structure

The checkout lives at `~/.config/hypr`. The link installer connects application directories
under `~/.config` to this checkout. Edit the files here to keep changes in version control.

| Path | Responsibility |
| --- | --- |
| [hyprland.lua](hyprland.lua), [init.lua](init.lua) | Session entry point, default commands and module loading order |
| [config/](config/) | `environment.lua` selects graphics and toolkits, `monitors.lua` lays out outputs, `appearance.lua` controls effects, `rules.lua` controls window behavior, `autostart.lua` starts the session and `keybinds.lua` defines shortcuts |
| [quickshell/](quickshell/) | `shell.qml` loads `modules/dashboard/` and `modules/overview/`. Shared widgets and services live in `common/` and `services/` |
| [waybar/](waybar/), [wofi/](wofi/), [swaync/](swaync/), [wlogout/](wlogout/) | Status bar, launcher, notifications and logout menu |
| [scripts/](scripts/) | Desktop actions, tmux workflows, installers, shortcut generation and validation |
| [diagnosticsd/](diagnosticsd/) | Python collectors, health rules, API and storage in `diagnosticsd/`, with `thresholds.toml` and `tests/` alongside it |
| [systemd/user/](systemd/user/) | User services, timers and path watchers for diagnostics, battery alerts, portal recovery and optional voice lock |
| [xdg-desktop-portal/](xdg-desktop-portal/) | Backend selection for each portal interface |
| [hypridle.conf](hypridle.conf), [hyprlock.conf](hyprlock.conf) | Idle actions and lock screen |
| [themes/](themes/), [Kvantum/](Kvantum/) | Shared templates, active theme link, Rofi picker and Qt styling |
| [modes/](modes/), [shaders/](shaders/) | Display mode configuration and grayscale shader |
| [kitty/](kitty/), [tmux/](tmux/), [nvim/](nvim/), [claude/](claude/) | Terminal, sessions, editor and Claude preferences |
| [agents/](agents/), [codex/](codex/), [claude-cursed/](claude-cursed/) | Shared agent guidance, Codex settings and isolated local Claude Code settings |
| [btop/](btop/), [fastfetch/](fastfetch/), [yazi/](yazi/) | Resource monitor, system summary and terminal file manager |
| [legacy-conf-backup/](legacy-conf-backup/) | Archived configuration excluded from Lua startup |

## Optimizations

| Area | What the configuration does |
| --- | --- |
| Rendering | Intel handles the desktop and NVIDIA remains available for per-app offload. Variable frame rate lets Hyprland skip idle redraws. Blur is disabled while animations, shadows and inactive dimming stay enabled. |
| Display power | The laptop panel defaults to 1920×1080 at 60 Hz. The external HP Z24i runs in portrait at 60 Hz. Unlisted outputs use their preferred mode. |
| Dashboard | While active, the dashboard requests a snapshot every two seconds. It fetches history once a minute only on the diagnostics overview. Media controls receive MPRIS updates directly. |
| Background jobs | A one-minute systemd timer checks battery state. Portal recovery uses a path watcher and a 30-minute timer. Both jobs exit between checks. |
| Power and cooling | **Super + Shift + P** toggles balanced and performance profiles. **Super + Shift + F** toggles maximum and automatic fan control. Waybar refreshes after each toggle and every minute. |

### Hardware assumptions

[environment.lua](config/environment.lua) checks the PCI vendors of card0 and card1
at startup. With both GPUs present, Intel is first and NVIDIA remains available
for HDMI and rendering fallback. Other layouts use Hyprland's device discovery.
GPU selection takes effect at login. The HDMI port requires NVIDIA even when Intel renders.
Check output names in [monitors.lua](config/monitors.lua) on other machines.
This laptop uses `eDP-1` and `HDMI-A-1`. It locks after five idle minutes without DPMS blanking.

Use `SUPER + SHIFT + W` and choose `HDMI-A-1` to select an MP4 or WebM lock wallpaper.
FFmpeg prepares a silent 30 fps RGB24 loop, center-cropped to 360 × 576 for this
portrait monitor (about 18 MiB/s of cache, up to 60 seconds). Select a still to
remove the video. Stock Hyprlock displays the poster image.

For motion, run `scripts/build-hyprlock-video.sh` with the Hyprlock 0.9.8 build
dependencies, including hyprwayland-scanner, CMake and Ninja. The local renderer
patch leaves PAM and session locking unchanged. Link `scripts/hyprlock-launch.sh`
to `~/.local/bin/hyprlock` ahead of /usr/bin in PATH. Remove that link to revert.
The launcher uses stock Hyprlock if the video is missing or incomplete, the
local build is unavailable, or the system version changes. If the video locker
exits with an error, the launcher tries stock once. A crash after the session
has locked may still need manual recovery if Hyprland refuses a second locker.
The laptop display accepts still images only.

HDMI follows the driver's preferred mode. This laptop's optional NVIDIA override
uses a synthetic HP Z24i profile (1920×1200 at 59.95 Hz, portrait) for the
HDMI-to-VGA converter on 0000:01:00.0, HDMI-0. It can keep a disconnected
screen visible. Before changing displays, disable the override by renaming
`/etc/modprobe.d/90-z24i.conf` to `90-z24i.conf.disabled` and rebooting.
If the module loads from an initramfs, rebuild it after changing the override.
If NVIDIA cannot read the monitor's EDID, the driver may offer only 1024×768
or lower. An unidentified 1024×768 output gets scale 0.8 for a 960×1280
portrait workspace. Identified displays use scale 1.
Reconnect the cable or adapter to retry detection. Forcing an
unlisted mode can cause repeated display failures and high GPU usage.
The fan helper expects two NBFC channels and skips changes when it cannot read their state.
Power profiles require `power-profiles-daemon`.

### Theme switching

Choose Gruvbox, Catppuccin Mocha, Tokyo Night, Nord or Rosé Pine in the picker.
Hyprland, Waybar, Kitty, tmux, Quickshell and SwayNC reload on selection.
Other applications may need reopening. GTK themes, icon packs and cursors depend on
local installations.

[The switcher](scripts/theme-switch.py) renders the [bundled templates](themes/gruvbox/)
into `themes/generated/` and updates `themes/current`. Git tracks the link but ignores
generated files. Keep the committed link pointing to `gruvbox` so fresh clones work.

### Clipboard history

Clipcat stores up to 100 standard clipboard entries in the session runtime directory;
primary mouse selections are ignored and images over 10 MiB are skipped. The runtime
directory is removed when the user service stops. Inside the picker, **Alt + S**
restores the selection and saves it to a numbered register. **Alt + 0–9** recalls
a register even after **Ctrl + Delete** clears history. **Delete** removes one item.
Use your application's paste shortcut after restoring a clip. Password-manager MIME markers are ignored, but
unmarked sensitive text can still enter history.

## Installation

Use Hyprland 0.56 with Lua support. Install Waybar, Quickshell, awww, Waypaper,
SwayNC, Clipcat, hypridle, hyprlock, Kitty, Dolphin, Wofi, Rofi, wl-clipboard, jq,
curl, Python 3.11+, hyprsunset and the
desktop portals listed above. Black and white mode also needs hyprshade. Review `init.lua`
and `config/autostart.lua` for local application choices before login.

Clone into an unused `~/.config/hypr` and run from that directory.

```bash
git clone https://github.com/obiwankenobi699/hyprland.config.git ~/.config/hypr
cd ~/.config/hypr
bash scripts/install-links.sh --dry-run
bash scripts/install-links.sh --install
bash scripts/setup-diagnostics.sh
```

The installer skips correct links and saves existing application paths in
`~/.config/.hypr-link-backups`. Run `bash scripts/install-links.sh --restore`
to undo managed links. Restore skips paths replaced by the user. Service setup is separate.
See [Maintenance](#maintenance) for the battery and portal units. Choose a wallpaper in Waypaper,
then run `bash scripts/health-check.sh` inside Hyprland.

### Coding agents

Codex reads `~/.codex/config.toml`, `~/.codex/AGENTS.md` and rules under
`~/.codex/rules/`. Claude Code reads `~/.claude/settings.json` and
`~/.claude/CLAUDE.md`. The link setup keeps those editable sources here:

```bash
bash scripts/setup-agent-config.sh --dry-run
bash scripts/setup-agent-config.sh --install
```

The installer preserves replaced files in `~/.local/state/hypr-agent-config-backups/`.
Both agents use [global.md](agents/global.md) for personal guidance. In this repository,
Codex reads [AGENTS.md](AGENTS.md), and [CLAUDE.md](CLAUDE.md) imports it for Claude Code.
Codex's sandbox and approval defaults live in [config.toml](codex/config.toml);
the [rules file](codex/rules/guardrails.rules) requests approval for Git publishing,
staging and destructive commands. Claude Code has matching `ask` rules in
[settings.json](claude/settings.json). These are approval prompts, not a substitute
for reviewing commands; Codex's existing generated approval history stays in
`~/.codex/rules/default.rules`. Restart either agent to load changed global rules.

`claude-cursed` runs the same Claude Code binary with an isolated
`~/.claude-cursed` profile and the local Ollama API. Run
`bash scripts/setup-claude-cursed-model.sh` once to prepare a compatible
`claude-cursed:qwen38` alias from the already installed Qwen3.8 GGUF. The source
model remains untouched; Ollama stores the prepared alias outside this repository.
`claude-cursed models` lists local candidates with tool support. At launch the
Hex profile builds its `/model` menu from this list, excluding cloud entries,
the two incompatible source tags and the reserved `:local` tag. Default routes
to the selected Ollama model. The launcher loads only user settings to avoid
project routing overrides. Project settings and local approvals are skipped.
`claude-cursed model NAME` saves a default, and `claude-cursed --model NAME`
uses a model for one session. Start the local Ollama server before launching it.
The `claude-cursed:qwen38` model is configured for a 32K context window;
larger projects may need a model configured for at least 64K.
Use `scripts/cc-tmux.sh claude-cursed /path/to/project` to open its separate
tmux cockpit, or choose `claude-cursed` in the **Super + Shift + D** picker.
The cockpit sidebar keeps your purple buddy visible for both Claude profiles;
the cursed profile adds horns, drifting sparks and a flashing grin.
[buddy.py](dev_tool/buddy.py) draws small terminal sprites based on
[your original portrait](dev_tool/assets/purple-buddy.png). Codex keeps its terminal mark.

## Keybindings

### Workbench

Open the dashboard with `SUPER+D`. Use the search mode selector for Apps, Projects,
Actions or Shortcuts. Projects scans `~/Main`, `~/Rice`, `~/PycharmProjects`,
`~/Projects` and `~/.config` plus top-level home repositories when selected.
Select a project, then choose Claude, claude-cursed or Codex to start or resume its tmux session.
The original interactive picker remains on `SUPER+SHIFT+D`. Lua 5.4+ is needed for shortcut search.

Actions opens diagnostics, wallpaper and display pickers, the power toggle, health checks,
updates and workspace profiles. Each profile explicitly focuses its numbered workspace
and launches installed applications. Repeated launches may open new windows.

| Workspace | Profile | Applications |
|---|---|---|
| 1 | Development | Kitty, Neovim, Zen |
| 2 | Research | Zen, Okular, Obsidian |
| 3 | Monitoring | btop, user journal |
| 4 | Communication | Thunderbird, Vesktop, Telegram |
| 5 | Focus | Neovim |

In Diagnostics → Overview, choose a metric and a 1h, 6h or 24h range. The minute
samples leave gaps when data is unavailable. NVIDIA utilization requires an active
DRM device and `nvidia-smi`. The dashboard falls back to `sysinfo.sh` when diagnostics
is offline. Waybar refreshes fan and power state after a toggle and every 60 seconds.

### Display modes

Display modes are available through `SUPER+CTRL+1..2`, or `SUPER+SHIFT+M` for
the Wofi picker:

- `1` Standard
- `2` Black & White

Standard uses a neutral `hyprsunset` identity transform. Black & White uses
the whole-display `hyprshade` grayscale shader. Install the Arch package with
`paru -S hyprshade` if it is not already installed.

### Quick Reference

Generated by `lua scripts/shortcuts.lua --write`.

#### Applications

| Key | Action |
|---|---|
| `SUPER + B` | Zen browser |
| `SUPER + C` | Shortcut viewer |
| `SUPER + D` | Dashboard |
| `SUPER + E` | Dolphin |
| `SUPER + R` | App launcher |
| `SUPER + Return` | Terminal |
| `SUPER + SHIFT + D` | Agent cockpit |
| `SUPER + SHIFT + E` | Exit Hyprland |
| `SUPER + SHIFT + T` | Theme picker |
| `SUPER + T` | Terminal |
| `SUPER + TAB` | Workspace overview |
| `XF86Calculator` | Calculator |
| `XF86Launch2` | Theme picker (OMEN) |

#### Windows

| Key | Action |
|---|---|
| `Insert` | Float window |
| `SUPER + ALT + H` | Resize 10px H |
| `SUPER + ALT + J` | Resize 10px J |
| `SUPER + ALT + K` | Resize 10px K |
| `SUPER + ALT + L` | Resize 10px L |
| `SUPER + ALT + P` | Power profile |
| `SUPER + CTRL + H` | Resize 40px H |
| `SUPER + CTRL + J` | Resize 40px J |
| `SUPER + CTRL + K` | Resize 40px K |
| `SUPER + CTRL + L` | Resize 40px L |
| `SUPER + CTRL + V` | Toggle split |
| `SUPER + F` | Fullscreen |
| `SUPER + P` | Pseudo tiling |
| `SUPER + Q` | Close window |
| `SUPER + SHIFT + F` | Fan max or auto |
| `SUPER + SHIFT + H` | Move H |
| `SUPER + SHIFT + J` | Move J |
| `SUPER + SHIFT + K` | Move K |
| `SUPER + SHIFT + L` | Move L |
| `SUPER + SHIFT + P` | Power profile |
| `SUPER + SHIFT + V` | Swap split |
| `SUPER + SHIFT + grave` | Send to scratchpad |
| `SUPER + Space` | Float window |
| `SUPER + V` | Clipboard history |
| `SUPER + down` | Focus down |
| `SUPER + grave` | Scratchpad |
| `SUPER + left` | Focus left |
| `SUPER + mouse:272` | Drag window |
| `SUPER + mouse:273` | Resize window |
| `SUPER + right` | Focus right |
| `SUPER + up` | Focus up |

#### Workspaces

| Key | Action |
|---|---|
| `SUPER + 0` | Workspace 10 |
| `SUPER + 1` | Workspace 1 |
| `SUPER + 2` | Workspace 2 |
| `SUPER + 3` | Workspace 3 |
| `SUPER + 4` | Workspace 4 |
| `SUPER + 5` | Workspace 5 |
| `SUPER + 6` | Workspace 6 |
| `SUPER + 7` | Workspace 7 |
| `SUPER + 8` | Workspace 8 |
| `SUPER + 9` | Workspace 9 |
| `SUPER + SHIFT + 0` | Send to workspace 10 |
| `SUPER + SHIFT + 1` | Send to workspace 1 |
| `SUPER + SHIFT + 2` | Send to workspace 2 |
| `SUPER + SHIFT + 3` | Send to workspace 3 |
| `SUPER + SHIFT + 4` | Send to workspace 4 |
| `SUPER + SHIFT + 5` | Send to workspace 5 |
| `SUPER + SHIFT + 6` | Send to workspace 6 |
| `SUPER + SHIFT + 7` | Send to workspace 7 |
| `SUPER + SHIFT + 8` | Send to workspace 8 |
| `SUPER + SHIFT + 9` | Send to workspace 9 |

#### System

| Key | Action |
|---|---|
| `SUPER + CTRL + 1` | Standard display |
| `SUPER + CTRL + 2` | Black and white |
| `SUPER + CTRL + S` | Save screen |
| `SUPER + ESCAPE` | Lock now |
| `SUPER + L` | Choose lock screen |
| `SUPER + N` | Notifications |
| `SUPER + O` | List displays |
| `SUPER + S` | Save and copy area |
| `SUPER + SHIFT + A` | Agent monitor |
| `SUPER + SHIFT + ESCAPE` | Logout menu |
| `SUPER + SHIFT + G` | Review diff |
| `SUPER + SHIFT + M` | Display modes |
| `SUPER + SHIFT + N` | Dismiss notifications |
| `SUPER + SHIFT + S` | Copy area |
| `SUPER + SHIFT + W` | Lock wallpaper |
| `SUPER + U` | System update |
| `SUPER + W` | Wallpaper |
| `XF86AudioLowerVolume` | Adjust audio |
| `XF86AudioMute` | Adjust audio |
| `XF86AudioRaiseVolume` | Adjust audio |
| `XF86MonBrightnessDown` | Adjust brightness |
| `XF86MonBrightnessUp` | Adjust brightness |

#### Dashboard

| Key | Action |
|---|---|
| `Ctrl + K` | Focus search |
| `Ctrl + Tab` | Compact sidebar |
| `Escape` | Close dashboard |

#### Tmux

| Key | Action |
|---|---|
| `Ctrl + B then Shift + Q` | End current session and all its windows (y to confirm) |

#### Clipboard picker

| Key | Action |
|---|---|
| `Alt + 0–9` | Recall a register |
| `Alt + S` | Save to a numbered register |
| `Ctrl + Delete` | Confirm clearing history |
| `Delete` | Remove selected clip |
| `Enter` | Restore selected clip |
| `Esc` | Close clipboard picker |

## Troubleshooting

Run repository scripts from `~/.config/hypr`.

| Symptom | First checks |
| --- | --- |
| A shortcut does nothing | Check `hyprctl configerrors` and inspect `hyprctl binds -j` for conflicting bindings. Reload with `hyprctl reload` after editing Lua. |
| Waybar is missing | Check `pgrep -x waybar` and validate the configuration with `jq empty waybar/config`. If Waybar is stopped, launch `waybar` from a terminal to see errors. |
| An app uses default settings | Preview missing links with `bash scripts/install-links.sh --dry-run`. Review the proposed backups before running the installer. |
| The theme fails to load | Check `readlink themes/current`. Run `./scripts/theme-switch.py gruvbox` to return to the bundled theme. |
| Diagnostics are offline | Inspect `systemctl --user status diagnosticsd.service` and the user journal. Basic system stats remain available through the fallback script. |
| Screen sharing or KDE Connect input fails | Run `bash scripts/portal-health.sh --check` to inspect the portal interfaces without restarting services. |

## Maintenance

Run `bash scripts/validate.sh` for offline checks and `bash scripts/health-check.sh`
inside the running desktop. After changing shortcuts in [config/keybinds.lua](config/keybinds.lua),
run `lua scripts/shortcuts.lua --write` to refresh this guide and the Neovim cheatsheet.

### Optional setup

| Script | Purpose |
| --- | --- |
| [setup-battery-notify.sh](scripts/setup-battery-notify.sh) | Install battery notifications and their timer |
| [setup-portal-health.sh](scripts/setup-portal-health.sh) | Install the portal health timer and path watcher |
| [setup-system-maintenance.sh](scripts/setup-system-maintenance.sh) | Configure package cache and power policy defaults |
| [setup-voice-lock.sh](scripts/setup-voice-lock.sh) | Enable experimental local voice locking with PocketSphinx |

Voice lock is disabled by default. When enabled, it listens continuously for two
spoken “lock” detections within five seconds. It can lock the session but cannot unlock it.
Disable it with `systemctl --user disable --now voice-lock.service`.

### Updates and data

- Review local changes with `git status` before pulling updates. Keep a separate backup
  of local settings and data outside the checkout. Use `bash scripts/system-update.sh`
  for package updates.
- Restart `diagnosticsd.service` after updating the daemon. It imports legacy
  `history.csv` once into `history.sqlite3` and retains the original. To export a
  fresh copy, run `python3 -m diagnosticsd --export-csv > export.csv` from
  `diagnosticsd/` using an unused output filename.

## Credits and Resources

### Project Components

- **Hyprland**: [hyprland.org](https://hyprland.org)
- **Waybar**: [github.com/Alexays/Waybar](https://github.com/Alexays/Waybar)
- **Kitty**: [sw.kovidgoyal.net/kitty](https://sw.kovidgoyal.net/kitty/)
- **Gruvbox Theme**: [github.com/morhetz/gruvbox](https://github.com/morhetz/gruvbox)

## License

This configuration is provided as-is for personal use. Individual components may have their own licenses.

---
