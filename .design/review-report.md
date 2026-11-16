# Desktop UX and Arch review — 2026-11-11

## Implementation follow-up

### November 12 verification

- After reboot, live Hyprland is 0.57.2 and the running kernel is 7.2.15.
  Proton VPN's daemon is active; this checks service health, not VPN tunnel connectivity.
  There are no failed system or user units. SwayNC remains a single active service.
- Compact layout now uses fixed grid positions and equal sidebar widths, preventing
  the launcher from moving when switching between overview and controls.
  Added dashboard-local Ctrl+Tab, documented in README and the Neovim cheatsheet;
  the live compositor bind inventory has no conflicting Ctrl+Tab binding.
- Verified Ctrl+Tab at 1100×820 with visible focus on the sidebar switch and all
  controls/calendar accessible. Screenshot: `/tmp/hypr-compact-controls-verified.png`.
- A temporary silent MPRIS test service verified metadata display, paused-state
  updates, disabled unsupported skip controls, and keyboard activation of Play.
  The backend received Play and changed state to Playing. Test service stopped.
  Screenshot: `/tmp/hypr-media-focus.png`. Actual application-specific MPRIS
  behavior and the physical portrait monitor remain untested.
- QML hot reload, Lua parsing, live config validation, portal check, and diff
  whitespace checks pass. The actual Qt6 qmllint emits type-resolution and existing
  unqualified/parent-property warnings; this is not a warning-free lint result.
  Earlier generic `qmllint` success should not be interpreted as full type validation.
- Root storage is now 91% used with about 6.7 GiB available. Read-only inspection
  found about 19 GiB in `/var/cache`, 1.3 GiB in `/var/log`, and 4.5 GiB in
  `/usr/local`; no removal is justified merely by those directory sizes.
  Retaining two cached package versions still yields 2.73 GiB in the paccache dry run.
  No caches or packages were removed, and no network settings were changed.

User preference supersedes UX-01 and UX-06 recommendations: preserve existing
transparency, dimming, wallpaper, gradients, and glow. No changes were made to
`config/appearance.lua` or Kitty configuration.

Implemented workspace names/numbers, centered clock, visible audio status,
dashboard workbench actions and existing-session selection, favorites/all-app
views, larger selected dashboard labels, responsive width with compact sidebar
selection, and native MPRIS media updates. The cockpit now distinguishes paths,
discovers `.git` files, preserves existing sessions, and handles picker cancellation.
SwayNC startup now uses the user service; the live session was transferred to it
and verified to have exactly one process and an active service.

Validation: Bash syntax, Lua syntax, JSON parsing, qmllint, installed Hyprland
config verification, live config errors, and diff whitespace checks passed.
An isolated tmux server verified same-basename isolation, reuse, three-pane
construction, typed custom paths, and cancellation without starting real agents.
Live screenshots verified 1480 px and 1100 px dashboard layouts and empty search;
Ctrl+K and Escape were exercised. Quickshell needed a cold restart after adding
an inline component; it then loaded successfully. Qt Wayland text-input warnings
appeared during synthetic keyboard navigation, so full keyboard coverage is not
claimed. Compact controls switching and active-media controls still need a manual
check, as does physical portrait-display behavior.

The health sweep remains 19 pass / 2 warnings / 1 failure (existing root usage).
Portal checks pass. Reboot, cache cleanup, VPN diagnosis, refresh-rate automation,
new project task definitions, and focus/presentation presets were not applied.
Screenshots: `/tmp/hypr-workbench-after.png`, `/tmp/hypr-workbench-compact.png`,
and `/tmp/hypr-workbench-search.png`.

## Scope and method

Reviewed the live 1920×1080 laptop desktop and dashboard, Lua configuration, Waybar, Kitty, dashboard QML, agent/tmux helpers, hardware/package inventory, storage, service status, and the repository health sweep. Screenshots: `/tmp/hypr-desktop-audit.png` and `/tmp/hypr-dashboard-audit.png`. Dashboard was opened for capture and closed afterward. No configuration, packages, services, display settings, or caches were changed.

This is a bounded desktop/workstation review, not a comprehensive security audit or a benchmark. An active package build was visible during inspection; its CPU load is not evidence of idle desktop overhead.

## Executive read

The existing Gruvbox desktop has useful automation and a coherent visual identity worth retaining. The highest-value improvements are clearer working surfaces, meaningful workspace/project navigation, and reliable system status rather than adding more widgets.

## Preserve

- Modular Lua configuration and clean live config validation.
- Keyboard-driven tiling, scratchpad, workspace overview, and explicit fullscreen behavior.
- Existing project picker, tmux cockpit, agent monitor, diff viewer, and command palette.
- Dashboard search, Escape dismissal, and visible search focus.
- Portal routing and self-healing, battery timer, and a single active CPU power-policy service.
- Visibility-gated dashboard polling: hidden components already avoid much unnecessary work.

## Scorecard

| Dimension | Score / 4 | Basis |
|---|---|---|
| Visual identity | 3 | Coherent warm Gruvbox surfaces and terminal typography |
| Readability | 2 | Wallpaper competes with logs; several dashboard labels are 9–10 px |
| Information hierarchy | 2 | Workspace identity absent; dashboard gives most space to installed apps |
| Workflow fit | 3 | Existing project/agent tooling provides a strong foundation |
| System feedback | 2 | Audio indicator has empty glyphs; notification service reports failure despite a running instance |
| Responsive behavior | Unverified | Only laptop rendered; fixed dashboard geometry conflicts with configured portrait width |
| Keyboard accessibility | Partially verified | Bind inventory has no exact duplicates; complete keyboard walkthrough not performed |
| Performance | Unscored | Build in progress; no controlled idle measurement |

Readability and information hierarchy matter most here: code, logs, agent state, and active project identity should be easier to scan than wallpaper and decorative status.

## Findings

| ID | Severity | Area / evidence | Current behavior and impact | Proposed correction |
|---|---|---|---|---|
| UX-01 | MEDIUM | Desktop screenshot; `config/appearance.lua:19`, `kitty/kitty.conf:3` | Both compositor and terminal apply transparency; detailed wallpaper shows through working text, with additional inactive dimming | Make work windows opaque at compositor level; use opaque Kitty backgrounds for code/logs, optional subtle background-only transparency for casual terminals |
| UX-02 | MEDIUM | `waybar/config:60`; screenshot | Every workspace uses the same dot, so workspace 4 has no visible identity | Display workspace numbers and a short active-workspace label; retain current numeric shortcuts |
| UX-03 | MEDIUM | `waybar/config:106` | Normal audio format is an icon whose configured values are all empty; status is not legible | Supply speaker/mute glyphs and useful volume text or tooltip |
| UX-04 | MEDIUM | Dashboard screenshot; `quickshell/modules/dashboard/Dashboard.qml:113` | Dense 9–10 px labels and an 85-app grid dominate a large overlay | Increase essential labels to 12–14 px; prioritize recent projects, agents, and jobs, with installed apps behind search |
| UX-05 | MEDIUM | `Dashboard.qml:39`, `config/rules.lua:49` | Dashboard requests 1480×820 with minimum width 1280; configured portrait display is effectively 1200 px wide | Bound window size to usable output geometry and reflow to fewer columns; verify on the external display |
| UX-06 | LOW | `config/appearance.lua:8` and `:29` | Gradient border plus glow competes with the content | Optional aesthetic change: solid amber active border, quiet inactive border, no continuous glow |
| WF-01 | MEDIUM | `scripts/cc-tmux.sh:60` | Session identity is only sanitized project basename; repositories with the same basename can reuse the wrong session | Derive identity from canonical path with a short hash; show readable basename separately |
| WF-02 | MEDIUM | `scripts/cc-tmux.sh:24` | Project discovery matches `.git` directories, omitting normal linked worktrees whose `.git` is a file | Include worktree roots in discovery, deduplicate canonical paths, preserve project picker behavior |
| SYS-01 | HIGH | `df -h /`; health sweep | Root partition 92% used, approximately 5.7 GiB available; build/update headroom is limited | Finish the active transaction, then review storage consumers and retained package versions; do not remove caches during the update |
| SYS-02 | MEDIUM | Live `hyprctl version`, package inventory, `uname -r` | Running Hyprland 0.56.2 vs installed 0.57.2; running kernel 7.2.11 vs installed 7.2.15 | Save work and reboot after update completion; recheck compositor and kernel versions |
| SYS-03 | MEDIUM | SwayNC journal; `config/autostart.lua` | systemd retries fail because another instance already runs | Use one startup owner, preferably a session-aware user service with the correct Wayland environment |
| SYS-04 | MEDIUM | `systemctl status proton.VPN.service` | VPN service failed with start-limit-hit | Diagnose first failure before restarting; do not infer VPN connectivity from a tray icon |

SYS-01 is a workstation reliability finding, not a visual-accessibility finding. UX-05 is a confirmed geometry mismatch in configuration, but actual portrait clipping has not been reproduced.

## Proposed rice: Gruvbox engineering workbench

- Canvas `#1d2021`, surface `#282828`, text `#ebdbb2`, amber `#fabd2f` for selection, green for successful/healthy status, red for failures. Retain the current wallpaper identity, but keep it behind opaque work surfaces.
- Keep JetBrains Mono for code and metrics. Use a readable sans serif such as Noto Sans for dashboard prose and labels, subject to checking installed fonts.
- Keep approximately 6 px inner gaps, 10–12 px outer gaps, 8–10 px corners, and a 2 px focus border. These are taste recommendations rather than defects.
- Keep the compact Waybar; put workspace identity at left, actual project/session context in the center instead of the static `~`, and essential status at right. Put detailed metrics in the dashboard.
- Reuse the existing palette and cockpit. Add searchable actions for project tasks, logs, local endpoints, and agent review. Do not automatically start containers or agents merely by selecting a repository.
- Offer explicit Focus, Build, and Present presets: Focus controls distraction/readability; Build shows job, disk, RAM and GPU status; Present hides private notifications and uses readable presentation sizing. Keep power policy independent of visual presets.
- Optional 144.15 Hz on AC and 60.20 Hz on battery, with manual override and hardware testing. Current 60 Hz setting is intentional, not a defect.

## Prioritized plan

### Now

1. Finish update/build, save work, and reboot; verify loaded versions.
2. Address root-disk headroom. Cache is about 19 GiB, but `paccache -d -k 2` only identified 2.73 GiB reclaimable across 155 candidates. Automatic pruning is already enabled; do not promise 19 GiB recovery.
3. Fix opaque work surfaces, workspace identity, and missing volume glyphs.
4. Resolve duplicate SwayNC ownership and investigate the failed VPN service.

### Next

1. Improve cockpit identity and worktree discovery before extending automation.
2. Use installed and shell-activated mise for per-project tools and named dev/test/log tasks. Avoid adding another environment manager without a specific gap.
3. Add project/agent/job views to the existing dashboard; enlarge labels and support narrow/portrait geometry.
4. Replace suitable shell polling with native Quickshell MPRIS and PipeWire bindings. Preserve current visibility gating; measure before claiming power savings.

### Later

1. Optional power-aware refresh-rate switching and stable GPU device aliases. Current sysfs mapping confirms card1 is Intel and card0 NVIDIA, but numbered DRM devices are not a durable identity.
2. GPU/VRAM display only while relevant workloads are active. RTX 3050 has 4 GiB VRAM; measured 28 MiB used during inspection. Avoid permanently polling the GPU for a decorative widget.
3. A restore-tested backup strategy appropriate to ext4; Btrfs-specific snapshot advice does not apply to the current filesystems.

## Verification

- `hyprctl configerrors`: clean.
- Repository health sweep: 19 pass, 2 warnings (orphans and existing worktree changes), 1 failure (root usage).
- `hyprctl binds -j`: no duplicate modmask/key/submap tuples found; this is not proof of ergonomic consistency.
- Desktop and dashboard captured and visually inspected at 1920×1080.
- Pacman database integrity passed; 20 orphan packages reported, not removed.
- Portal check within health sweep passed; explicit routing preserved.
- `paccache -d -k 2`: dry run only, 2.73 GiB reclaimable.
- Intel i5-12450H, approximately 16 GiB RAM, 4 GiB zram. About 9.4 GiB RAM available at measurement; low free RAM alone is not evidence of a memory shortage.

## Gaps and rejected changes

- No full keyboard, screen-reader, external-monitor, suspend/resume, or idle-power test.
- Weather was still loading in the one-second capture; insufficient evidence to call it broken.
- VPN root cause not established from the bounded journal inspection.
- Do not replace the desktop with a full dotfiles distribution: existing integrations are valuable and migration would add significant work.
- Do not add blur as a readability fix; opaque working surfaces solve the observed problem more directly.
- Do not attribute the observed heavy CPU load to Quickshell: a large compile was visibly running.
- No new skill/package installation needed; the existing Design Partner skill supplied the evidence/severity review method.

## Sources

- [Kitty configuration: background opacity](https://sw.kovidgoyal.net/kitty/conf/)
- [Hyprland monitor modes](https://wiki.hypr.land/configuring/core/monitors/)
- [Quickshell PipeWire service](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pipewire/Pipewire/)
- [Quickshell native integrations](https://quickshell.org/about/)
- [mise tools, environments, and tasks](https://mise.jdx.dev/walkthrough.html)
- [paccache manual](https://man.archlinux.org/man/paccache.8)

## Verdict

Needs changes for the inspected desktop UX. Workstation reliability has a higher-priority storage finding; complete that maintenance before substantial additions. Full accessibility and performance verdicts remain pending representative testing.
