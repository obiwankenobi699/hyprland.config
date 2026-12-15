# Hyprland Dotfiles Configuration

A modular Hyprland desktop with a Rofi theme picker and Gruvbox as the default.

> Hyprland loads `hyprland.lua`. Idle and lock settings remain in `hypridle.conf` and `hyprlock.conf`.

## Table of Contents

1. [Overview](#overview)
2. [Recent Changes](#recent-changes)
3. [Directory Structure](#directory-structure)
4. [System Architecture](#system-architecture)
5. [Configuration Components](#configuration-components)
6. [Installation](#installation)
7. [Theme System](#theme-system)
8. [Keybindings](#keybindings)
9. [Troubleshooting](#troubleshooting)
10. [Maintenance](#maintenance)

---

## Overview

### System Specifications

**Compositor**: Hyprland (Wayland)  
**Terminal**: Kitty  
**Bar**: Waybar  
**Launcher**: Wofi  
**Theme**: Gruvbox Dark Hard  
**Display Manager**: ly-dm  
**Configuration Management**: Git + Symlinks

### Design Philosophy

This configuration follows a single-source-of-truth approach where all configurations reside in `~/.config/hypr/` and are accessed through symbolic links. This ensures:

- Centralized version control
- Easy backup and restoration
- Consistent theming across applications
- Portable configuration across machines

---

## Recent Changes

### Workbench UX (November 2026)

- Transparency, wallpaper, inactive dimming, and window effects are preserved.
- Waybar shows workspace names/numbers, a centered clock, and visible volume/mute status.
- `SUPER+D` opens the workbench: Projects opens the existing cockpit picker,
  Agents opens its monitor, Review diff opens the existing diff panel, and Resume
  attaches to a selected running tmux session. Selecting a session does not start jobs.
- The app grid initially shows favorites; search always covers all applications.
  All apps / Favorites switches the unfiltered view. Existing `Ctrl+K`, arrow,
  Enter, and Escape navigation remains available.
- Dashboard size follows the output. Below 1300 px, a sidebar button switches
  between system overview and controls/calendar while keeping the launcher available.
  `Ctrl+Tab` switches that compact sidebar without moving the application panel;
  the shortcut is local to the dashboard and leaves focus on the sidebar button.
  The configured portrait display is 1200 px wide; external-monitor behavior still
  needs a physical display check.
- Media metadata and controls use native MPRIS updates instead of launching
  `playerctl` every second.
- Cockpit discovery includes `.git` files used by linked worktrees. New session
  names include a canonical-path hash to distinguish same-named projects. Old
  basename sessions are reused only when their recorded/current project matches;
  no existing sessions are renamed or removed. Escape cancels the project picker.
- `SUPER+SHIFT+D` opens the tmux cockpit picker for Claude or Codex, then a
  project. Each agent gets a separate session for the same project. The right pane
  shows shared Git state and tasks; Claude also shows its hook-based activity and
  cost metrics. Codex shows Git changes because it does not use the Claude hooks.
  Codex tasks are stored in `~/.codex/tasks.md`. `Alt+Space` opens the cockpit
  command palette; Claude-only prompt recall and cost items stay in Claude sessions.
  A restored session is reused only when its running agent matches the choice;
  a failed dashboard pane is restarted without replacing the agent conversation.
- SwayNC is started through its systemd user service after importing the Wayland
  environment, sharing ownership with D-Bus activation instead of starting a second
  unmanaged daemon. Portal routing is unchanged.

### Hybrid GPU, Power/Fan Controls, Dashboard & Theme Consistency

**GPU (HP Victus — Intel iGPU + NVIDIA RTX 3050)**

- `config/environment.lua` (sourced first) sets `AQ_DRM_DEVICES` to render Hyprland on the
  NVIDIA dGPU, plus Wayland-native toolkit env vars
- Qt theming enabled safely via `QT_QPA_PLATFORMTHEME=qt6ct` (Kvantum Gruvbox).
  Note: `QT_STYLE_OVERRIDE=kvantum` is intentionally avoided — it core-dumps KDE
  apps (systemsettings) with kvantum 1.1.8 + Qt 6.11

**Power & fan controls** (`scripts/`)

- `SUPER+SHIFT+P` — toggle ACPI platform profile balanced ↔ performance
  (via `power-profiles-daemon` over D-Bus, no sudo)
- `SUPER+SHIFT+F` — fans MAX ↔ auto for cooling/dust-cleaning (via `nbfc`)
- Both have live waybar indicators (power profile always shown; fan-max blinks
  red only when forced)

**Quickshell dashboard** (`SUPER+D`)

- New `quickshell/modules/dashboard/` — a movable floating window with clock,
  now-playing (playerctl), CPU/RAM/TEMP/BATT/DISK/UPTIME stats, quick toggles
  (wifi/bt/profile/fan/lock/logout) and volume/brightness sliders
- Reuses the `scripts/` helpers; Gruvbox-themed, self-contained

**Theme consistency — Gruvbox Dark Hard everywhere**

- Unified GTK (Gruvbox-Retro), cursor (Gruvbox-Retro), Qt icons
  (Gruvbox-Plus-Dark), Kvantum (opaque Gruvbox), and a new inline Gruvbox
  `yazi/theme.toml`. Fixed gsettings/qtct/kvantum mismatches

**Repo structure**

- Flattened `waybar` (was a broken phantom submodule) and `wofi` (was a vendored
  embedded clone) into the single repo so all configs are tracked normally
- `yazi/` and `Kvantum/` migrated into the repo and symlinked from `~/.config`

### Configuration Cleanup

**Hyprland Config Consolidation**

- Merged 4 duplicate `general {}` blocks into single clean configuration
- Consolidated 3 `decoration {}` blocks into unified block
- Fixed deprecated syntax: `animations { enabled = yes, please :) }` to `enabled = true`
- Migrated from `windowrule` v1 to `windowrulev2` syntax
- Added battery optimization: `misc { vfr = true }`
- Enhanced window interaction: `resize_on_border = true` with `extend_border_grab_area = 15`
- Added visual enhancements: `dim_inactive` with configurable `dim_strength`

## Directory Structure

- `config/` contains the active Lua modules. `legacy-conf-backup/` is archival.
- `scripts/` contains desktop actions, setup helpers and health checks.
- `systemd/user/` contains optional user units. `diagnosticsd/` contains the Python daemon and tests.
- Application directories are linked into `~/.config` by the installer.

## System Architecture

`hyprland.lua` loads `init.lua`, which defines application commands and loads environment, monitors,
appearance, rules, autostart and keybindings in that order. At login, awww and Waypaper restore the
wallpaper. Waybar, Quickshell, hypridle and the user services provide the desktop.

## Configuration Components

The HP Victus uses eDP-1 at 60 Hz and a portrait HDMI-A-1. Other outputs use preferred modes.
Keep the idle lock without DPMS blanking on this panel. Fan controls expect two NBFC channels.
Manual or mixed control returns to automatic on the next toggle. Unreadable state blocks changes.
Keep portal routing explicit for Hyprland screencasting, GTK file selection and KDE Connect remote input.

## Theme System

Press the HP Victus **OMEN** button (`XF86Launch2`) or **Super + Shift + T**.
Type to filter or use the arrow keys, then press Enter. Escape cancels.
The check mark shows the current palette. Wofi remains the app launcher.

Choose Gruvbox, Catppuccin Mocha, Tokyo Night, Nord or Rosé Pine. To apply
a theme directly, run `~/.config/hypr/scripts/theme-switch.py tokyo-night`.
Use `--help` for the names or `gruvbox` to restore the default.

The picker uses Rofi and Python 3. It renders the files in `themes/gruvbox/`
into `themes/generated/` and switches the `themes/current` symlink. The link
persists across logins. Keep it pointing to `gruvbox` in Git because the
generated directories are local. Reapply a theme by name after editing its
palette or the templates.

Hyprland, Waybar, Kitty, tmux, the Quickshell dashboard and SwayNC reload
on selection. Wofi, Hyprlock, wlogout, Yazi, btop and Neovim pick up the
colors when next opened. Wallpapers stay independent. The picker updates
GNOME interface settings, GTK 3, xsettingsd and qt5ct/qt6ct where configured.
GTK themes, cursors and icon packs use the names installed on this laptop.
Qt uses a recolored Kvantum theme. Some apps require a restart or use their
own styling, including some GTK 4 apps.

### Gruvbox Color Palette

#### Base Colors

```css
/* Dark Hard Variant */
@define-color bg0_hard    #1d2021;  /* Darkest background */
@define-color bg0         #282828;  /* Normal background */
@define-color bg1         #3c3836;  /* Elevated surfaces */
@define-color bg2         #504945;  /* Higher elevation */
@define-color bg3         #665c54;  /* Borders */

/* Foreground */
@define-color fg0         #fbf1c7;  /* Brightest text */
@define-color fg1         #ebdbb2;  /* Primary text */
@define-color fg2         #d5c4a1;  /* Secondary text */
@define-color fg3         #bdae93;  /* Tertiary text */
```

#### Accent Colors

```css
/* Primary Accents */
@define-color red         #fb4934;  /* Errors, urgent */
@define-color green       #b8bb26;  /* Success, active */
@define-color yellow      #fabd2f;  /* Warnings, highlights */
@define-color blue        #83a598;  /* Info, links */
@define-color purple      #d3869b;  /* Special elements */
@define-color aqua        #8ec07c;  /* Secondary highlights */
@define-color orange      #fe8019;  /* Accent elements */

/* Dimmed Variants */
@define-color red_dim     #cc2412;
@define-color green_dim   #98971a;
@define-color yellow_dim  #d79921;
@define-color blue_dim    #458588;
@define-color purple_dim  #b16286;
@define-color aqua_dim    #689d6a;
@define-color orange_dim  #d65d0e;
```

### Application-Specific Theming

```mermaid
graph TD
    A[Gruvbox Palette] --> B[Hyprland]
    A --> C[Kitty]
    A --> D[Waybar]
    A --> E[Btop]
    A --> F[Wofi]
    A --> G[Neovim]
    
    B --> H[Border Colors]
    C --> I[Terminal Colors]
    D --> J[Bar Styling]
    E --> K[Graph Colors]
    F --> L[Launcher Theme]
    G --> M[Editor Theme]
    
    style A fill:#b8bb26,stroke:#282828,color:#282828
    style B fill:#fb4934,stroke:#282828,color:#fbf1c7
    style C fill:#fabd2f,stroke:#282828,color:#282828
    style D fill:#83a598,stroke:#282828,color:#fbf1c7
    style E fill:#d3869b,stroke:#282828,color:#fbf1c7
    style F fill:#8ec07c,stroke:#282828,color:#282828
    style G fill:#fe8019,stroke:#282828,color:#282828
```

### Kitty Terminal Theme

**File**: `kitty/style.conf`

```conf
# Background and Foreground
background #1c1917
foreground #ebdbb2

# Cursor
cursor #fabd2f
cursor_text_color #282828

# Selection
selection_foreground #282828
selection_background #fabd2f

# URL Color
url_color #fe8019

# Black
color0  #282828
color8  #928374

# Red
color1  #fb4934
color9  #fb4934

# Green
color2  #b8bb26
color10 #b8bb26

# Yellow
color3  #fabd2f
color11 #fabd2f

# Blue
color4  #83a598
color12 #83a598

# Magenta
color5  #d3869b
color13 #d3869b

# Cyan
color6  #8ec07c
color14 #8ec07c

# White
color7  #ebdbb2
color15 #fbf1c7
```

### Waybar Theme

**File**: `waybar/style.css`

```css
* {
  font-family: "Maple Mono NF", "JetBrains Mono Nerd Font", monospace;
  font-size: 13px;
  font-weight: 500;
  min-height: 0;
}

#waybar {
  background: transparent;
  color: #ebdbb2;
  margin: 8px 16px;
}

#workspaces button {
  color: #fabd2f;
  background: rgba(60, 56, 54, 0.85);
  padding: 0.5rem 1.2rem;
  margin: 2px 3px;
  border-radius: 6px;
}

#workspaces button.active {
  color: #b8bb26;
  background: #3c3836;
  font-weight: 600;
}

#clock {
  color: #83a598;
  background: rgba(60, 56, 54, 0.85);
  padding: 0.6rem 2rem;
  border-radius: 8px;
}

#battery {
  color: #b8bb26;
}

#battery.charging {
  color: #8ec07c;
}

#battery.warning:not(.charging) {
  color: #fabd2f;
}

#battery.critical:not(.charging) {
  color: #fb4934;
}
```

---

## Installation

Use Hyprland 0.56 with Lua support. Install Waybar, Quickshell, awww, Waypaper, SwayNC,
hypridle, hyprlock, Kitty, Dolphin, Wofi, jq, curl, Python 3.11+, hyprsunset and the
desktop portals listed above. Black and white mode also needs hyprshade. Review `init.lua`
and `config/autostart.lua` for local application choices before login.

Clone into an unused `~/.config/hypr` and run from that directory.

```bash
bash scripts/install-links.sh --dry-run
bash scripts/install-links.sh --install
bash scripts/setup-diagnostics.sh
```

The installer skips correct links and saves existing application paths in
`~/.config/.hypr-link-backups`. Run `bash scripts/install-links.sh --restore`
to undo managed links. Restore skips paths replaced by the user. Service setup is separate.
See Maintenance for the battery and portal units. Choose a wallpaper in Waypaper,
then run `bash scripts/health-check.sh` inside Hyprland.

## Keybindings

### Workbench

Open the dashboard with `SUPER+D`. Use the search mode selector for Apps, Projects,
Actions or Shortcuts. Projects scans `~/Main`, `~/Rice`, `~/PycharmProjects`,
`~/Projects` and `~/.config` plus top-level home repositories when selected.
Select a project, then choose Claude or Codex to start or resume its tmux session.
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
| `SUPER + V` | Toggle split |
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

## Troubleshooting

### Common Issues

#### Waybar Not Appearing

**Symptom**: Status bar missing after login

**Diagnosis**:

```bash
# Check if running
ps aux | grep waybar

# Check logs
waybar --log-level debug
```

**Solutions**:

1. Check Waybar configuration syntax
   ```bash
   # Validate JSON
   jsonlint ~/.config/waybar/config
   ```

2. Restart Waybar
   ```bash
   killall waybar && waybar &
   ```

3. Check for missing fonts
   ```bash
   fc-list | grep -i "nerd\|jetbrains"
   ```

#### Keybindings Not Working

**Symptom**: Keyboard shortcuts don't trigger actions

**Solutions**:

1. Check for syntax errors
   ```bash
   # View Hyprland log
   cat ~/.local/share/hyprland/hyprland.log | grep -i "error\|warn"
   ```

2. Reload configuration
   ```bash
   hyprctl reload
   ```

3. Check for conflicts with `hyprctl binds -j`.

#### Symlinks Broken

**Symptom**: Applications use default configs instead of custom ones

**Diagnosis**:

```bash
# Check symlink status
ls -la ~/.config/kitty
```

**Solution**:

```bash
cd ~/.config/hypr
bash scripts/install-links.sh --dry-run
bash scripts/install-links.sh --install
```

#### Theme Not Applied

**Symptom**: Applications don't use Gruvbox colors

**Solutions**:

1. Check environment variables
   ```bash
   echo $GTK_THEME
   ```

2. Verify theme files exist
   ```bash
   ls ~/.config/hypr/kitty/style.conf
   ls ~/.config/hypr/waybar/style.css
   ```

3. Restart applications
   ```bash
   # Example for kitty
   killall kitty
   kitty &
   ```

### Debug Commands

```bash
# View Hyprland version
hyprctl version

# List active windows
hyprctl clients

# List monitors
hyprctl monitors

# View current bindings
hyprctl binds

# Reload Hyprland config
hyprctl reload

# View active workspace
hyprctl activeworkspace
```

---

## Maintenance

Run `bash scripts/validate.sh` for offline validation. The daemon imports the adjacent legacy
`history.csv` once into `history.sqlite3` and retains the CSV. From `diagnosticsd/`, run
`python3 -m diagnosticsd --export-csv > export.csv` for a fresh copy. Use a separate output file.
The loopback API on port 17373 serves `/health`, `/findings`, `/history?limit=1440` and
`/snapshot` (health and findings together). Restart diagnosticsd after updating its code.

### One-Time Setup

```bash
# Stateful battery notifications without a permanent polling shell
bash scripts/setup-battery-notify.sh

# Optional always-listening PocketSphinx experiment (disabled by default)
# Prerequisite: yay -S pocketsphinx (pw-record comes from pipewire-audio)
# bash scripts/setup-voice-lock.sh

# Conservative package-cache and power-policy defaults
bash scripts/setup-system-maintenance.sh

# Event-driven + 30-minute portal recovery for KDE Connect remote input
bash scripts/setup-portal-health.sh
```

The portal health timer and path watcher are managed by the existing user
systemd instance. They do not create a resident shell process. Verify the
RemoteDesktop route at any time with `bash scripts/portal-health.sh --check`.

The optional voice-lock listener is retained for experimentation but is disabled
by default because false detections can interrupt normal work. When explicitly
enabled, it performs local keyword spotting and can only start `hyprlock`; it
never unlocks the session. It requires two separately spoken “lock” detections
within five seconds and uses the default PipeWire/PulseAudio input. Inspect it with
`systemctl --user status voice-lock.service` and
`journalctl --user -u voice-lock.service`. To tune recognition, add systemd
environment overrides for `VOICE_LOCK_PHRASE`, `VOICE_LOCK_THRESHOLD`, or
`VOICE_LOCK_CONFIRM_WINDOW` (the default threshold is `1e-5`), then restart the
service. Smaller threshold values are more sensitive. Disable the always-listening
microphone with `systemctl --user disable --now voice-lock.service`.

### Regular Tasks

#### Weekly

```bash
# Update official, AUR, and installed Flatpak packages in one transaction
bash scripts/system-update.sh

# Read-only desktop, package, and portal health sweep
bash scripts/health-check.sh

# Verify symlinks
ls -la ~/.config | grep '\->'
```

#### Monthly

```bash
# Review and clean backups
cd ~/.config/hypr
ls -ld waybar/bak_*

# Update themes
# Check for theme updates in respective repositories

# Review reported orphan packages before removing anything
pacman -Qdt
```

### Backup Strategy

#### Git-Based Backup

```bash
# Review and commit only the intended files
cd ~/.config/hypr
git diff
git add path/to/reviewed-file
git commit -m "chore: update desktop configuration"

# Push to remote
git push origin main
```

#### Full System Backup

```bash
# Backup entire config directory
tar -czf hypr-backup-$(date +%Y%m%d).tar.gz ~/.config/hypr

# Move to backup location
mv hypr-backup-*.tar.gz ~/Backups/
```

### Update Procedure

```bash
# Pull latest changes
cd ~/.config/hypr
git pull origin main

# Restart affected services
killall waybar && waybar &

# Reload Hyprland
hyprctl reload
```

---

## Scripts Reference

See `scripts/install-links.sh` for link management and Maintenance for service setup.

## Credits and Resources

### Project Components

- **Hyprland**: [hyprland.org](https://hyprland.org)
- **Waybar**: [github.com/Alexays/Waybar](https://github.com/Alexays/Waybar)
- **Kitty**: [sw.kovidgoyal.net/kitty](https://sw.kovidgoyal.net/kitty/)
- **Gruvbox Theme**: [github.com/morhetz/gruvbox](https://github.com/morhetz/gruvbox)

### Theme Resources

- Gruvbox Official Repository
- Catppuccin Theme (legacy reference)
- Nerd Fonts for icons

---

## License

This configuration is provided as-is for personal use. Individual components may have their own licenses.

---
