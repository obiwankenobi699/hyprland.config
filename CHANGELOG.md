# Desktop milestones

These versions track the configuration independently of Hyprland's version.
Dates below refer to the original commits. The older entries are retrospective
snapshots, grouped by the change a desktop user would notice. They have not
been tested against today's packages.

Use the [installation guide](readme.md#installation) for a new setup. To compare
two snapshots, run `git diff --stat OLD NEW` with the commit IDs below.

## v0.16.0 · Automatic video locker recovery

- Check the optional video locker at user startup and after pacman transactions.
  Rebuild against current libraries if the executable no longer loads.
- Validate the replacement before switching binaries. Keep the stock fallback
  and require a patch review when the system moves beyond Hyprlock 0.9.8.
- Follow the [opt-in instructions](readme.md#keep-motion-working-after-updates)
  once on existing installations. Static wallpapers require no changes.

## v0.15.0 · Live development tools

2026-12-31 · [4d8d695](https://github.com/obiwankenobi699/hyprland.config/commit/4d8d695244986dd660eb32a042c6584fcbb9e732)

- Add Playwright and share tool switches across managed Codex and Claude sessions.
  Closing Kitty preserves the selection. Rebooting clears it.
- Restart pre-update clients once. Review global selections before opening other projects.

## v0.14.0 · Idle locking and HDMI motion

2026-12-29 · [87095ac](https://github.com/obiwankenobi699/hyprland.config/commit/87095aca0811638362531d5426bbcd122c300176)

- Lock after five idle minutes while keeping both panels powered.
- Add an optional video background on HDMI-A-1 with a static poster for stock Hyprlock.

## v0.13.0 · Display recovery and clipboard workflow

2026-12-26 · [d6af6cc](https://github.com/obiwankenobi699/hyprland.config/commit/d6af6cc4ba12c1485af9df17e9620af77dc7b66b)

- Detect Intel and NVIDIA device order and prefer advertised HDMI timings.
- Search Clipcat history with Super + V, save registers and use theme-aware launchers.
  Avoid copying unmarked secrets into clipboard history.

## v0.12.0 · Agent profiles and local tools

2026-12-25 · [354d837](https://github.com/obiwankenobi699/hyprland.config/commit/354d837207819157bea45b8e623b5154d9c68261)

- Link agent settings and approval rules, add an isolated local Claude profile and
  expand the tool relay. Review trust and approval settings before linking profiles.

## v0.11.0 · Project workspaces

2026-12-18 · [52adc9a](https://github.com/obiwankenobi699/hyprland.config/commit/52adc9a895b039ecfeedf8c4778398a07c935180)

- Reuse tmux project sessions, manage services from the palette and view tool health.
- Refresh dashboard controls and launcher favorites. Pause overview queries while hidden.

## v0.10.0 · Themes and setup recovery

2026-12-16 · [263aafb](https://github.com/obiwankenobi699/hyprland.config/commit/263aafb77ff41d33e5f6a6cc38aa7224bd82fec4)

- Introduce the desktop theme picker, reversible application links and generated shortcuts.
- Store diagnostics history in SQLite and restore the previous display mode on failure.

## v0.9.0 · Optional voice locking

2026-12-01 · [18b0ab0](https://github.com/obiwankenobi699/hyprland.config/commit/18b0ab0e42a2e6827393631580bb629b232dcc58)

- Add an opt-in local microphone listener for locking only. Review the continuous
  listening behavior before enabling the user service.

## v0.8.0 · Hyprland compatibility and dashboard refresh

2026-11-16 · [9f31f0c](https://github.com/obiwankenobi699/hyprland.config/commit/9f31f0c4f64ee382e3cb0167fa2c4e71c8992a73)

- Update startup, environment and window rules alongside launcher, media and Waybar changes.
  Verify compositor compatibility before reusing these rules on a different release.

## v0.7.0 · Portal recovery and window management

2026-10-14 · [25b6a21](https://github.com/obiwankenobi699/hyprland.config/commit/25b6a214fa2f570c9d17f095c72936a38704306c)

- Automate portal maintenance, redesign the command center and group Waybar indicators.
- Update window management rules and shortcuts.

## v0.6.0 · Desktop diagnostics

2026-08-31 · [efa171a](https://github.com/obiwankenobi699/hyprland.config/commit/efa171a33207808731f0a0bfd2430e5f3f8f896a)

- Add a dashboard for monitoring the desktop and refine development workflows.

## v0.5.0 · Native Lua migration

2026-08-01 · [6358947](https://github.com/obiwankenobi699/hyprland.config/commit/635894791dd873016d13f4eecd25fd826c0a54a0)

- Move from the legacy Hyprland configuration to a Lua entry point and modules.
  Check for Lua support before moving forward from an earlier snapshot.

## v0.4.0 · Hybrid graphics and tmux cockpit

2026-06-27 · [48cf8fb](https://github.com/obiwankenobi699/hyprland.config/commit/48cf8fb8b809ae428467d8e459d5d34accc1e786)

- Add hybrid GPU settings, laptop power and fan controls, a Quickshell dashboard
  and a tmux command palette with a review queue. Fan controls are hardware-specific.

## v0.3.0 · Session locking and Hyprland 0.55.2

2026-05-24 · [7641fd9](https://github.com/obiwankenobi699/hyprland.config/commit/7641fd9603345bbab0e891125cd655aeaafc97fc)

- Introduce Hyprlock and hypridle settings, refresh notifications and adapt the
  legacy configuration syntax for Hyprland 0.55.2.

## v0.2.0 · Gruvbox and Hyprland 0.53

2026-05-07 · [cb40653](https://github.com/obiwankenobi699/hyprland.config/commit/cb40653946cb324b282fee74a9ebd865f2339bb6)

- Adopt Gruvbox styling, tune graphics settings and update Hyprland 0.53 syntax.

## v0.1.0 · Initial desktop

2026-01-10 · [1ffb084](https://github.com/obiwankenobi699/hyprland.config/commit/1ffb08487be8e9323019fdf9c75c8709a26ccbfd)

- Capture the original desktop configuration before the later launcher, theme
  and lock-screen changes.
