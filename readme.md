# Hyprland Dotfiles Configuration

A clean, modular Wayland desktop environment built on Hyprland with unified Gruvbox theming and centralized configuration management.

> Current configuration note: Hyprland 0.56 uses `hyprland.lua` and the modules in
> `config/`. Older `.conf` source-chain examples later in this document are historical
> reference material and are not the active entrypoint. `hypridle.conf` and
> `hyprlock.conf` remain daemon-specific configs; no `hyprland.conf` or `hyprpaper.conf`
> is used.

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

- New `env.conf` (sourced first) sets `AQ_DRM_DEVICES` to render Hyprland on the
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

**Scripts Created**

- `hypr_consolidate.sh` - Automated config cleanup and single-block writer
- `hypr_symlink.sh` - Symlink creation automation
- `kitty_warm.sh` - Kitty theme warming script
- `waybar_fix.sh` - Waybar syntax and module fixes
- `keybinds_fix.sh` - Keybinding conflict resolution

### Symlink Structure

Established `~/.config/hypr/` as configuration source with symlinks for:

- kitty
- waybar
- btop
- wofi
- nvim
- fastfetch

Verification: `ls -la ~/.config/ | grep '\->'`

### Theme Unification - Gruvbox Dark

**Kitty Terminal**

- Converted from Catppuccin Mocha to Gruvbox Dark
- Warmed background: `#282828` to `#1c1917`
- Updated cursor color: `#fabd2f`
- Updated URL color: `#fe8019`

**Waybar**

- Fixed deprecated syntax errors
- Added battery module with state indicators (charging/warning/critical)
- Optimized dimensions: height `35px` to `28px`
- Improved spacing with proper margins
- Reduced module padding for cleaner appearance
- Applied Gruvbox Elongated theme with transparent modules

**Btop**

- Added Gruvbox theme variants (soft, standard, zsh-compatible)

### Keybinding Updates

**Fixed Conflicts**

- Changed resize bindings: `bind` to `binde` for hold-to-repeat
- Removed `SUPER+R` conflict (hyprctl reload vs wofi)
- Removed `SUPER+N` conflict (wifi menu vs swaync)

**New Bindings**

- Added fine resize: `SUPER+ALT+HJKL` (10px increments)
- Improved window management shortcuts

---

## Directory Structure

```
~/.config/hypr/
├── hyprland.lua               # Hyprland 0.56+ entry point
├── init.lua                    # Module loader and shared commands
├── config/                     # Lua compositor modules
│   ├── environment.lua
│   ├── monitors.lua
│   ├── autostart.lua
│   ├── appearance.lua
│   ├── keybinds.lua
│   └── rules.lua
├── readme.md                  # This file
│
├── battery-notify/
│   └── battery_notify.sh      # Battery notification script
│
├── btop/
│   ├── btop.conf              # System monitor config
│   ├── btop.conf.bak          # Backup
│   └── themes/
│       ├── gruvbox-soft.theme
│       ├── gruvbox.theme
│       └── gruvbox-zsh.theme
│
├── fastfetch/
│   └── config.jsonc           # System info display
│
├── kitty/
│   ├── kitty.conf             # Terminal config
│   ├── kitty.conf.bak         # Backup
│   ├── style.conf             # Gruvbox styling
│   ├── current-theme.conf     # Active theme
│   └── current-theme1.conf    # Theme variant
│
├── nvim/
│   ├── init.lua               # Neovim entry point
│   ├── lazy-lock.json         # Plugin lock file
│   └── lua/
│       ├── configs/           # Plugin configurations
│       ├── custom/            # Custom modules
│       ├── plugins/           # Plugin definitions
│       ├── cheatsheet/        # Cheatsheet configs
│       ├── autocmds.lua       # Auto commands
│       ├── chadrc.lua         # NvChad config
│       ├── mappings.lua       # Keymaps
│       └── options.lua        # Editor options
│
├── themes/                    # Empty - centralized themes in apps
│
├── waybar/
│   ├── config                 # Module configuration
│   ├── style.css              # Gruvbox elongated styling
│   └── bak_*/                 # Timestamped backups
│
├── wlogout/
│   ├── layout_1, layout_2     # Menu layouts
│   ├── style_1.css, style_2.css
│   └── icons/                 # Power menu icons
│
└── wofi/
    ├── config/config          # Launcher settings
    ├── style.css              # Main styling
    ├── colors.css             # Color definitions
    ├── src/                   # Theme sources
    │   ├── gruvbox/
    │   ├── mocha/
    │   ├── frappe/
    │   ├── latte/
    │   └── macchiato/
    └── assets/                # Theme previews
```

### Symbolic Link Map

```mermaid
graph LR
    A[~/.config/hypr/] --> B[Source of Truth]
    
    B --> C[~/.config/kitty/]
    B --> D[~/.config/waybar/]
    B --> E[~/.config/btop/]
    B --> F[~/.config/wofi/]
    B --> G[~/.config/nvim/]
    B --> H[~/.config/fastfetch/]
    
    C -.symlink.-> I[kitty/]
    D -.symlink.-> J[waybar/]
    E -.symlink.-> K[btop/]
    F -.symlink.-> L[wofi/]
    G -.symlink.-> M[nvim/]
    H -.symlink.-> N[fastfetch/]
    
    style A fill:#282828,stroke:#fabd2f,color:#ebdbb2
    style B fill:#3c3836,stroke:#b8bb26,color:#ebdbb2
```

---

## System Architecture

### Boot to Desktop Flow

```mermaid
sequenceDiagram
    participant Boot as System Boot
    participant DM as ly-dm
    participant Hypr as Hyprland
    participant Conf as Config Files
    participant Apps as Applications
    
    Boot->>DM: Start Display Manager
    DM->>DM: User Login
    DM->>Hypr: Execute Hyprland
    Hypr->>Conf: Read hyprland.conf
    Conf->>Conf: Source variables.conf
    Conf->>Conf: Source monitors.conf
    Conf->>Conf: Source keybinds.conf
    Conf->>Conf: Source windowrules.conf
    Conf->>Conf: Source autostart.conf
    Hypr->>Apps: Launch waybar
    Hypr->>Apps: Launch hyprpaper
    Hypr->>Apps: Launch notification daemon
    Apps-->>Hypr: Services Running
    Hypr->>DM: Desktop Ready
```

### Configuration Loading Order

```mermaid
graph TD
    A[hyprland.conf] --> B[variables.conf]
    B --> C[monitors.conf]
    C --> D[keybinds.conf]
    D --> E[windowrules.conf]
    E --> F[autostart.conf]
    
    F --> G[waybar]
    F --> H[hyprpaper]
    F --> I[notification daemon]
    F --> J[polkit agent]
    
    style A fill:#fb4934,stroke:#282828,color:#282828
    style F fill:#b8bb26,stroke:#282828,color:#282828
```

### Application Launch Flow

```mermaid
flowchart LR
    A[User Input] --> B{Keybind Detected}
    B --> C[Hyprland Executor]
    C --> D{Application Type}
    
    D -->|Terminal| E[kitty]
    D -->|Launcher| F[wofi]
    D -->|Browser| G[firefox]
    
    E --> H[Read Config]
    F --> I[Read Config]
    G --> J[Read Config]
    
    H --> K{Symlink?}
    I --> K
    J --> K
    
    K -->|Yes| L[~/.config/hypr/app/]
    K -->|No| M[Standard Path]
    
    L --> N[Apply Configuration]
    M --> N
    
    N --> O[Window Rules Applied]
    O --> P[Application Running]
    
    style B fill:#fabd2f,stroke:#282828,color:#282828
    style K fill:#83a598,stroke:#282828,color:#282828
```

---

## Configuration Components

### Hyprland Core Files

#### hyprland.conf

Main configuration entry point that sources all modular configs.

**Key Sections**:

```conf
# Source modular configurations
source = ~/.config/hypr/variables.conf
source = ~/.config/hypr/monitors.conf
source = ~/.config/hypr/keybinds.conf
source = ~/.config/hypr/windowrules.conf
source = ~/.config/hypr/autostart.conf

# General settings (consolidated)
general {
    gaps_in = 5
    gaps_out = 10
    border_size = 2
    col.active_border = rgb(b8bb26)
    col.inactive_border = rgb(3c3836)
    layout = dwindle
    resize_on_border = true
    extend_border_grab_area = 15
}

# Decoration (consolidated)
decoration {
    rounding = 8
    active_opacity = 1.0
    inactive_opacity = 0.9
    drop_shadow = true
    shadow_range = 4
    shadow_render_power = 3
    col.shadow = rgba(1a1a1aee)
    dim_inactive = true
    dim_strength = 0.2
}

# Animations (fixed syntax)
animations {
    enabled = true
    bezier = myBezier, 0.05, 0.9, 0.1, 1.05
    animation = windows, 1, 7, myBezier
    animation = windowsOut, 1, 7, default, popin 80%
    animation = border, 1, 10, default
    animation = fade, 1, 7, default
    animation = workspaces, 1, 6, default
}

# Misc optimizations
misc {
    vfr = true
    disable_hyprland_logo = true
    disable_splash_rendering = true
}
```

#### variables.conf

Environment variables and global settings.

```conf
# GTK Theme
env = GTK_THEME,Gruvbox-Dark

# Qt Theme
env = QT_QPA_PLATFORMTHEME,qt5ct
env = QT_STYLE_OVERRIDE,kvantum

# Cursor Theme
env = XCURSOR_THEME,Adwaita
env = XCURSOR_SIZE,24

# Default Applications
env = TERMINAL,kitty
env = BROWSER,firefox
env = EDITOR,nvim

# Wayland Environment
env = XDG_CURRENT_DESKTOP,Hyprland
env = XDG_SESSION_TYPE,wayland
env = XDG_SESSION_DESKTOP,Hyprland

# Graphics
env = GBM_BACKEND,nvidia-drm
env = __GLX_VENDOR_LIBRARY_NAME,nvidia
env = WLR_NO_HARDWARE_CURSORS,1
```

#### monitors.conf

Display configuration.

```conf
# Laptop display
monitor = eDP-1, 1920x1080@60, 0x0, 1.0

# External monitor (if connected)
monitor = HDMI-A-1, 1920x1080@60, 1920x0, 1.0

# Fallback for unknown monitors
monitor = , preferred, auto, 1.0
```

#### keybinds.conf

Keyboard shortcuts (conflicts resolved).

**Window Management**:

```conf
# Focus
bind = SUPER, H, movefocus, l
bind = SUPER, L, movefocus, r
bind = SUPER, K, movefocus, u
bind = SUPER, J, movefocus, d

# Move windows
bind = SUPER SHIFT, H, movewindow, l
bind = SUPER SHIFT, L, movewindow, r
bind = SUPER SHIFT, K, movewindow, u
bind = SUPER SHIFT, J, movewindow, d

# Resize (fixed: bind -> binde for repeat)
binde = SUPER CTRL, H, resizeactive, -40 0
binde = SUPER CTRL, L, resizeactive, 40 0
binde = SUPER CTRL, K, resizeactive, 0 -40
binde = SUPER CTRL, J, resizeactive, 0 40

# Fine resize (new)
binde = SUPER ALT, H, resizeactive, -10 0
binde = SUPER ALT, L, resizeactive, 10 0
binde = SUPER ALT, K, resizeactive, 0 -10
binde = SUPER ALT, J, resizeactive, 0 10
```

**Application Launchers**:

```conf
# Terminal
bind = SUPER, RETURN, exec, kitty

# Application launcher (conflict resolved: removed R for reload)
bind = SUPER, D, exec, wofi --show drun

# Browser
bind = SUPER, B, exec, firefox

# File manager
bind = SUPER, E, exec, thunar
```

**System Controls**:

```conf
# Close window
bind = SUPER, Q, killactive

# Exit Hyprland
bind = SUPER SHIFT, M, exit

# Lock screen
bind = SUPER, ESCAPE, exec, hyprlock

# Logout menu
bind = SUPER SHIFT, ESCAPE, exec, wlogout

# Screenshot
bind = , PRINT, exec, grim -g "$(slurp)" - | wl-copy
bind = SHIFT, PRINT, exec, grim - | wl-copy
```

#### windowrules.conf

Window-specific behavior (migrated to v2 syntax).

```conf
# Float specific windows
windowrulev2 = float, class:^(pavucontrol)$
windowrulev2 = float, class:^(blueman-manager)$
windowrulev2 = float, class:^(nm-connection-editor)$

# Workspace assignments
windowrulev2 = workspace 2, class:^(firefox)$
windowrulev2 = workspace 3, class:^(Code)$
windowrulev2 = workspace 4, class:^(spotify)$

# Opacity rules
windowrulev2 = opacity 0.95 0.85, class:^(kitty)$
windowrulev2 = opacity 1.0 1.0, class:^(firefox)$

# Size rules
windowrulev2 = size 800 600, class:^(pavucontrol)$
windowrulev2 = center, class:^(pavucontrol)$
```

#### autostart.conf

Services launched at startup.

```conf
# Status bar
exec-once = waybar &

# Wallpaper
exec-once = hyprpaper &

# Notification daemon (if using swaync)
exec-once = swaync &

# Authentication agent
exec-once = /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 &

# Network manager applet
exec-once = nm-applet --indicator &

# Battery notifications
exec-once = ~/.config/hypr/battery-notify/battery_notify.sh &
```

---

## Theme System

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

### Prerequisites

**Required Packages** (Arch Linux):

```bash
sudo pacman -S hyprland waybar kitty wofi ly polkit-gnome \
               network-manager-applet fastfetch btop neovim \
               grim slurp wl-clipboard hyprpaper
```

**AUR Packages**:

```bash
yay -S hyprlock-git
```

### Setup Process

#### Step 1: Clone Repository

```bash
# Backup existing configs if any
mv ~/.config/hypr ~/.config/hypr.bak

# Clone this repository
cd ~/.config
git clone <your-repo-url> hypr
cd hypr
```

#### Step 2: Create Symlinks

**Automated Method**:

```bash
# Use the provided script
bash hypr_symlink.sh
```

**Manual Method**:

```bash
# Remove existing configs
rm -rf ~/.config/kitty
rm -rf ~/.config/waybar
rm -rf ~/.config/btop
rm -rf ~/.config/wofi
rm -rf ~/.config/nvim
rm -rf ~/.config/fastfetch

# Create symlinks
ln -s ~/.config/hypr/kitty ~/.config/kitty
ln -s ~/.config/hypr/waybar ~/.config/waybar
ln -s ~/.config/hypr/btop ~/.config/btop
ln -s ~/.config/hypr/wofi ~/.config/wofi
ln -s ~/.config/hypr/nvim ~/.config/nvim
ln -s ~/.config/hypr/fastfetch ~/.config/fastfetch
```

#### Step 3: Verify Symlinks

```bash
ls -la ~/.config | grep '\->'
```

Expected output shows arrows pointing to `hypr/` subdirectories:

```
kitty -> /home/user/.config/hypr/kitty
waybar -> /home/user/.config/hypr/waybar
btop -> /home/user/.config/hypr/btop
...
```

#### Step 4: Configure Display Manager

```bash
# Enable ly-dm
sudo systemctl enable ly.service
sudo systemctl start ly.service
```

#### Step 5: Set Wallpaper

```bash
# Create wallpaper directory
mkdir -p ~/Pictures/wallpaper

# Copy your wallpaper
cp /path/to/wallpaper.jpg ~/Pictures/wallpaper/

# Edit hyprpaper.conf to point to your wallpaper
```

#### Step 6: First Login

1. Logout of current session
2. At ly-dm, select Hyprland
3. Login with credentials
4. Desktop should load with all configurations applied

### Post-Installation

**Verify Services**:

```bash
# Check Waybar
ps aux | grep waybar

# Check wallpaper daemon
ps aux | grep hyprpaper

# Check all Hyprland processes
hyprctl clients
```

**Test Keybindings**:

- `SUPER + RETURN` - Open terminal
- `SUPER + D` - Launch application menu
- `SUPER + Q` - Close window
- `SUPER + 1-9` - Switch workspaces

---

## Keybindings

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
| `SUPER + T` | Terminal |
| `SUPER + TAB` | Workspace overview |
| `XF86Calculator` | Calculator |
| `XF86Launch2` | HP Manager |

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

3. Check for conflicts (conflicts with R and N resolved in keybinds_fix.sh)

#### Symlinks Broken

**Symptom**: Applications use default configs instead of custom ones

**Diagnosis**:

```bash
# Check symlink status
ls -la ~/.config/kitty
```

**Solution**:

```bash
# Recreate symlink
rm ~/.config/kitty
ln -s ~/.config/hypr/kitty ~/.config/kitty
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
rm -rf waybar/bak_*  # Keep only recent backups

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

### Automation Scripts

**hypr_consolidate.sh** - Configuration cleanup

- Merges duplicate blocks
- Fixes syntax errors
- Optimizes config structure

**hypr_symlink.sh** - Symlink automation

- Creates all required symlinks
- Verifies link integrity
- Handles existing configs

**kitty_warm.sh** - Kitty theme adjustment

- Adjusts background warmth
- Updates cursor colors
- Applies Gruvbox palette

**waybar_fix.sh** - Waybar corrections

- Fixes syntax errors
- Updates module configuration
- Applies Gruvbox elongated theme

**keybinds_fix.sh** - Keybinding resolution

- Removes conflicts
- Updates deprecated syntax
- Adds fine-grained controls

---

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
