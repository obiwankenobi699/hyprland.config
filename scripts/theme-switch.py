#!/usr/bin/python3
"""Pick a desktop palette or apply one by name."""
import argparse
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
THEMES = ROOT / "themes"
CURRENT = THEMES / "current"
CONFIG = Path.home() / ".config"

# Background, two surfaces, border, muted, secondary, foreground, bright,
# red, green, yellow, blue, purple, aqua, orange.
PALETTES = {
    "gruvbox": ("Gruvbox", "Gruvbox-Retro", "Gruvbox-Plus-Dark", "gruvbox",
                "1d2021 282828 3c3836 504945 665c54 a89984 ebdbb2 fbf1c7 "
                "fb4934 b8bb26 fabd2f 83a598 d3869b 8ec07c fe8019"),
    "catppuccin": ("Catppuccin Mocha", "Catppuccin-Mocha", "Tela-circle-purple", "catppuccin",
                   "1e1e2e 252536 313244 45475a 585b70 a6adc8 cdd6f4 f5e0dc "
                   "f38ba8 a6e3a1 f9e2af 89b4fa cba6f7 94e2d5 fab387"),
    "tokyo-night": ("Tokyo Night", "Tokyo-Night", "Tela-circle-blue", "tokyonight",
                    "1a1b26 1f2335 292e42 414868 565f89 a9b1d6 c0caf5 e0e6ff "
                    "f7768e 9ece6a e0af68 7aa2f7 bb9af7 7dcfff ff9e64"),
    "nord": ("Nord", "Nordic-Blue", "Nordzy", "nord",
             "2e3440 353c4a 3b4252 434c5e 4c566a aab6ca d8dee9 eceff4 "
             "bf616a a3be8c ebcb8b 81a1c1 b48ead 88c0d0 d08770"),
    "rose-pine": ("Rosé Pine", "Rose-Pine", "Tela-circle-pink", "rosepine",
                  "191724 1f1d2e 26233a 403d52 524f67 908caa e0def4 fffaf3 "
                  "eb6f92 9ccfd8 f6c177 7db4cd c4a7e7 9ccfd8 ebbcba"),
}


def render(text, name):
    if name == "gruvbox":
        return text
    colors = dict(zip(PALETTES["gruvbox"][-1].split(), PALETTES[name][-1].split(), strict=True))
    # Additional shades used by Wofi, Kitty, Kvantum and the dashboard.
    for source, target in {
        "201f1c": "1d2021", "302e29": "282828", "f1e4c6": "ebdbb2", "e7b453": "d3869b",
        "1c1917": "1d2021", "1a1a1a": "1d2021", "232526": "282828", "2d2f30": "3c3836",
        "928374": "a89984", "cc241d": "fb4934", "98971a": "b8bb26", "d79921": "fabd2f",
        "458588": "83a598", "b16286": "d3869b", "689d6a": "8ec07c", "d65d0e": "fe8019",
        "fe8018": "fe8019", "d8dee9": "ebdbb2", "3c4454": "3c3836", "f0e3c4": "fbf1c7",
    }.items():
        colors[source] = colors[target]

    def rgb(match):
        key = "%02x%02x%02x" % tuple(map(int, match.groups()))
        if key not in colors:
            return match[0]
        return "rgba(" + ", ".join(map(str, bytes.fromhex(colors[key]))) + ","

    text = re.sub(r"(#|rgba\()([a-fA-F0-9]{6})(?=(?:[a-fA-F0-9]{2})?\b)",
                  lambda m: m[1] + colors.get(m[2].lower(), m[2]), text)
    return re.sub(r"rgba\((\d+),\s*(\d+),\s*(\d+),", rgb, text)


def generate(name):
    base = THEMES / "gruvbox"
    if name == "gruvbox":
        return base
    output = THEMES / "generated" / name
    output.mkdir(parents=True, exist_ok=True)
    for source in base.iterdir():
        if not source.is_file():
            continue
        if source.name == "dashboard.json":
            colors = PALETTES[name][-1].split()
            dashboard = {
                "bg": "#" + colors[0], "bg2": "#" + colors[1],
                "bg3": "#" + colors[2], "bg4": "#" + colors[3],
                "fg": "#" + colors[6], "gray": "#" + colors[5],
                "green": "#" + colors[9], "orange": "#" + colors[14],
                "aqua": "#" + colors[13], "red": "#" + colors[8],
                "yellow": "#" + colors[10], "surface": "#" + colors[1],
                "surfaceRaised": "#" + colors[2], "border": "#" + colors[3],
                "focus": "#" + colors[10],
            }
            text = json.dumps(dashboard, indent=4) + "\n"
        else:
            text = render(source.read_text(), name)
        if source.name == "nvim":
            text = PALETTES[name][3] + "\n"
        elif source.name == "palette.lua":
            text = text.replace("Gruvbox-Retro", "Bibata-Modern-Ice")
        elif source.name == "kvantum.kvconfig":
            text = "[General]\ntheme=Desktop\n"
        (output / source.name).write_text(text)
    kv = output / "Desktop"
    kv.mkdir(exist_ok=True)
    for source in (ROOT / "Kvantum/Gruvbox").glob("Gruvbox.*"):
        (kv / ("Desktop" + source.suffix)).write_text(render(source.read_text(), name))
    return output


def pick(current):
    rows = []
    for name, (label, _, _, _, colors) in PALETTES.items():
        dots = " ".join(f'<span foreground="#{c}">●</span>' for c in colors.split()[8:13])
        rows.append(f"{dots}   {label}" + ("  ✓" if name == current else ""))
    menu = subprocess.run([
        "rofi", "-no-config", "-dmenu", "-i", "-markup-rows", "-no-custom",
        "-format", "i", "-p", "Theme", "-selected-row", str(list(PALETTES).index(current)),
        "-theme", CURRENT / "rofi.rasi", "-theme-str", "window { width: 440px; } listview { lines: 5; }",
    ], input="\n".join(rows) + "\n", text=True, stdout=subprocess.PIPE)
    if menu.returncode == 0 and menu.stdout.strip().isdigit():
        return list(PALETTES)[int(menu.stdout)]
    return None


def run(*args):
    if shutil.which(args[0]):
        subprocess.run(args, check=False)


def settings(name):
    _, gtk, icons, _, _ = PALETTES[name]
    cursor = "Gruvbox-Retro" if name == "gruvbox" else "Bibata-Modern-Ice"
    for key, value in (("gtk-theme", gtk), ("icon-theme", icons), ("cursor-theme", cursor)):
        run("gsettings", "set", "org.gnome.desktop.interface", key, value)
    for path, values in {
        "gtk-3.0/settings.ini": {"gtk-theme-name": gtk, "gtk-icon-theme-name": icons,
                                 "gtk-cursor-theme-name": cursor},
        "xsettingsd/xsettingsd.conf": {"Net/ThemeName": gtk, "Net/IconThemeName": icons,
                                       "Gtk/CursorThemeName": cursor},
        "qt5ct/qt5ct.conf": {"icon_theme": icons},
        "qt6ct/qt6ct.conf": {"icon_theme": icons},
    }.items():
        file = CONFIG / path
        if not file.is_file() or file.is_symlink():
            continue
        original = text = file.read_text()
        for key, value in values.items():
            line = f'{key} "{value}"' if "/" in key else f"{key}={value}"
            text = re.sub("^" + re.escape(key) + r"[ =].*$", line, text, flags=re.M)
        if text != original:
            file.write_text(text)
    run("hyprctl", "reload")
    run("hyprctl", "setcursor", cursor, "24")
    for process, signal in (("xsettingsd", "HUP"), ("kitty", "USR1"), ("waybar", "USR2")):
        run("pkill", "-" + signal, "-u", str(os.getuid()), "-x", process)
    run("timeout", "3", "swaync-client", "-rs")
    if shutil.which("tmux") and subprocess.run(["tmux", "has-session"], stderr=subprocess.DEVNULL).returncode == 0:
        run("tmux", "source-file", CURRENT / "tmux.conf")
    # Quickshell watches its source files, not the parent of the palette symlink.
    os.utime(ROOT / "quickshell/modules/dashboard/Theme.qml")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("theme", nargs="?", choices=PALETTES)
    args = parser.parse_args()
    with Path(__file__).open() as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        current = CURRENT.resolve().name
        name = args.theme or pick(current if current in PALETTES else "gruvbox")
        if not name or (not args.theme and name == current):
            return
        output = generate(name)
        link = THEMES / ".next"
        link.unlink(missing_ok=True)
        link.symlink_to(output.relative_to(THEMES))
        link.replace(CURRENT)
        settings(name)
        run("notify-send", "Desktop theme", PALETTES[name][0])


if __name__ == "__main__":
    try:
        main()
    except OSError as error:
        run("notify-send", "-u", "critical", "Theme switch failed", str(error))
        sys.exit(str(error))
