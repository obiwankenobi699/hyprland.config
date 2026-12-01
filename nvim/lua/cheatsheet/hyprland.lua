-- Hyprland keybindings organized by category
return {
  {
    title = "Applications",
    badge = "apps",
    items = {
      { "SUPER + T", "Terminal (Kitty)" },
      { "SUPER + B", "Browser (Firefox)" },
      { "SUPER + E", "File Manager" },
      { "SUPER + R", "App Launcher" },
      { "SUPER + S", "Screenshot" },
      { "SUPER + D", "Dashboard (Quickshell)" },
      { "SUPER+SHIFT+D", "Claude/Codex tmux cockpit" },
      { "CTRL + TAB", "Dashboard: switch compact sidebar (narrow windows only)" },
    }
  },
  {
    title = "Window Management",
    badge = "windows",
    items = {
      { "SUPER + Q", "Kill window" },
      { "SUPER + F", "Fullscreen" },
      { "SUPER + SPACE", "Toggle floating" },
      { "SUPER + P", "Toggle pseudo-tiling" },
      { "SUPER + V", "Rotate current split" },
      { "SUPER+SHIFT+V", "Swap split children" },
      { "SUPER + `", "Show scratchpad" },
      { "SUPER+SHIFT+`", "Send window to scratchpad" },
      { "INSERT", "Toggle floating (focused)" },
    }
  },
  {
    title = "Focus",
    badge = "switch",
    items = {
      { "SUPER + ←", "Window left" },
      { "SUPER + →", "Window right" },
      { "SUPER + ↑", "Window up" },
      { "SUPER + ↓", "Window down" },
    }
  },
  {
    title = "Move Windows",
    badge = "move",
    items = {
      { "SUPER+SHIFT+H", "Move left" },
      { "SUPER+SHIFT+L", "Move right" },
      { "SUPER+SHIFT+K", "Move up" },
      { "SUPER+SHIFT+J", "Move down" },
    }
  },
  {
    title = "Resize",
    badge = "resize",
    items = {
      { "SUPER+CTRL+H", "Resize left" },
      { "SUPER+CTRL+L", "Resize right" },
      { "SUPER+CTRL+K", "Resize up" },
      { "SUPER+CTRL+J", "Resize down" },
      { "SUPER+ALT+H/J/K/L", "Fine resize (10px)" },
    }
  },
  {
    title = "Workspaces",
    badge = "workspace",
    items = {
      { "SUPER + 1-9", "Switch workspace" },
      { "SUPER + 0", "Workspace 10" },
      { "SUPER+SHIFT+1-9", "Move to workspace" },
    }
  },
  {
    title = "System & Power",
    badge = "system",
    items = {
      { "Volume Up/Down", "Adjust volume" },
      { "Brightness Up/Down", "Adjust brightness" },
      { "SUPER+SHIFT+P", "Power profile (balanced/perf)" },
      { "SUPER+ALT+P", "Power profile (compatibility alias)" },
      { "SUPER+SHIFT+F", "Fans max <-> auto (cleaning)" },
    }
  },
  {
    title = "Screenshots",
    badge = "capture",
    items = {
      { "SUPER+SHIFT+S", "Copy area" },
      { "SUPER+CTRL+S", "Save full screen" },
    }
  },
  {
    title = "Notifications",
    badge = "notify",
    items = {
      { "SUPER + N", "Toggle notifications" },
      { "SUPER+SHIFT+N", "Dismiss all" },
    }
  },
  {
    title = "Misc",
    badge = "misc",
    items = {
      { "SUPER + L", "Lock screen" },
      { "SUPER + ESCAPE", "Lock screen" },
      { "SUPER + SHIFT + ESCAPE", "Logout menu" },
      { "SUPER + O", "Display settings" },
      { "SUPER + C", "This cheatsheet" },
      { "SUPER + TAB", "Workspace overview" },
      { "SUPER+SHIFT+E", "Exit Hyprland" },
    }
  },
}
