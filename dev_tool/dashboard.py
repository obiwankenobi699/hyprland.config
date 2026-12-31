#!/usr/bin/python3
"""One compact terminal frame, with cached local usage and service data."""
from datetime import datetime
import json
import os
from pathlib import Path
import re
import sqlite3
import sys
import time
import unicodedata

import tools
import buddy

NOW = time.time()
CODEX = Path(os.getenv("CODEX_HOME", tools.HOME / ".codex"))
CACHE = Path(os.getenv("XDG_CACHE_HOME", tools.HOME / ".cache")) / "cc-cockpit/v2"
WIDTH = max(1, int(sys.argv[2]) - 1)
HEIGHT = int(sys.argv[3]) - 1
AGENT = sys.argv[1]
DIM, TEXT, GREEN, GOLD, RED, CYAN = 246, 223, 142, 214, 203, 109
if AGENT == "claude-cursed":
    DIM, TEXT, GREEN, GOLD, RED, CYAN = 146, 189, 121, 177, 204, 141


def read(path):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return {}


def cache(path, data):
    try:
        tools.save(path, data)
    except OSError:
        pass  # Read-only terminals can still display a fresh frame.


def clip(value):
    used = 0
    chars = []
    for c in str(value):
        size = 0 if unicodedata.combining(c) else 2 if unicodedata.east_asian_width(c) in ("W", "F") else 1
        if size < 0 or not c.isprintable():
            c, size = " ", 1
        if used + size > WIDTH:
            break
        used += size
        chars.append(c)
    return "".join(chars)


def row(value, color=TEXT):
    return f"\033[38;5;{color}m{clip(value)}\033[0m"


def section(title, hint=""):
    label = " " + title + " "
    if len(label) + len(hint) + 4 > WIDTH:
        hint = ""
    rule = "─" * max(0, WIDTH - len(label) - len(hint) - 2)
    return row(label, CYAN) + row(rule, 239) + row(" " + hint, DIM)


def usage(account=False):
    # Bound the read even for very large conversation histories.
    try:
        with sqlite3.connect((CODEX / "state_5.sqlite").as_uri() + "?mode=ro",
                             uri=True, timeout=.1) as db:
            query = "SELECT rollout_path FROM threads WHERE archived=0 "
            if account:
                query += "AND source IN ('cli','vscode') "
            else:
                query += "AND source='cli' AND cwd=? "
            rec = db.execute(query + "ORDER BY updated_at DESC LIMIT 1",
                             () if account else (str(tools.root()),)).fetchone()
        if not rec:
            return {}
        path = Path(rec[0]).resolve()
        if not path.is_relative_to((CODEX / "sessions").resolve()):
            return {}
        cached = CACHE / (("account" if account else tools.key()) + ".usage")
        data = read(cached)
        if data.get("path") != str(path):
            data = {"path": str(path)}
        size = path.stat().st_size
        pos = data.get("pos", 0)
        if size == pos:
            return data
        if size < pos:
            data, pos = {"path": str(path)}, 0
        with path.open("rb") as f:
            f.seek(max(pos, size - 1048576))
            for line in f:
                if not line.endswith(b"\n"):
                    break
                data["pos"] = f.tell()
                if b'"token_count"' not in line:
                    continue
                try:
                    event = json.loads(line)
                    payload = event["payload"]
                    if payload.get("type") != "token_count":
                        continue
                    stamp = datetime.fromisoformat(event["timestamp"]).timestamp()
                    if payload.get("info"):
                        info = payload["info"]
                        data["context"] = [info.get("model_context_window"),
                                           (info.get("last_token_usage") or {}).get("total_tokens"), stamp]
                    limits = payload.get("rate_limits") or {}
                    for field in ("primary", "secondary"):
                        window = limits.get(field) or {}
                        if window.get("window_minutes") in (300, 10080):
                            data[str(window["window_minutes"])] = [
                                window.get("used_percent"), window.get("resets_at"), stamp]
                except (KeyError, ValueError, AttributeError, TypeError):
                    continue
        cache(cached, data)
        return data
    except (sqlite3.Error, OSError, ValueError):
        return {}


def meter(label, left, suffix=""):
    left = max(0, min(100, round(left)))
    color = RED if left <= 10 else GOLD if left <= 25 else GREEN
    if WIDTH < 30:
        return row(f" {label:<5} {left:3}% {suffix}", color)
    size = min(16, WIDTH-25)
    n = round(left * size / 100)
    return (row(f" {label:<6} ", TEXT) + row("━" * n, color) + row("━" * (size-n), 239)
            + row(f" {left:3}% ", color) + row(f"{suffix:>8}", DIM))


def metrics():
    if AGENT == "claude-cursed":
        path = tools.HOME / ".claude-cursed/model"
        try:
            model = path.read_text().strip() or "claude-cursed:qwen38"
        except OSError:
            model = "claude-cursed:qwen38"
        return [row(" Ollama · local model", GREEN), row(" " + model, DIM)]
    if AGENT == "claude":
        path = tools.HOME / ".claude/metrics.json"
        m = read(path)
        if not m:
            return [row(" Claude metrics unavailable", DIM)]
        stale = "stale" if NOW - path.stat().st_mtime > 900 else ""
        activity = tools.HOME / ".claude/activity.log"
        recent = []
        if activity.is_file():
            with activity.open("rb") as stream:
                stream.seek(max(0, activity.stat().st_size-4096))
                last = stream.read().decode(errors="replace").strip().splitlines()
            if last:
                parts = last[-1].split("\t")
                if len(parts) >= 3 and parts[2].startswith(str(tools.root()) + "/"):
                    recent.append(row(f" Last: {parts[1]} {Path(parts[2]).name}", DIM))
        return [row(f" Claude · {m.get('model', '—')}  ${m.get('cost', '—')} {stale}"),
                row(f" Context used {m.get('ctx', '—')}% · global", DIM)] + recent
    data = usage()
    latest = usage(True)
    lines = []
    for key, label in (("300", "5h"), ("10080", "Week")):
        used, reset, stamp = max(data.get(key, [None, None, 0]),
                                 latest.get(key, [None, None, 0]), key=lambda v: v[2])
        if used is None or not reset or reset <= NOW:
            lines.append(row(f" {label:<7} waiting for usage", DIM))
            continue
        minutes = int((reset - NOW) / 60)
        suffix = (f"{minutes // 1440}d {minutes // 60 % 24}h" if minutes >= 1440
                  else f"{minutes // 60}h {minutes % 60:02}m")
        if NOW - stamp > 900:
            suffix = "stale"
        lines.append(meter(label, 100-used, suffix))
    window, count, stamp = data.get("context", (0, None, 0))
    lines.append(meter("Ctx ~", 100-100*count/window, "stale" if NOW-stamp > 900 else "")
                 if window and count is not None else row(" Context unavailable", DIM))
    return lines


def git():
    raw = tools.output("git", "--no-optional-locks", "status", "-bz", "--porcelain=v1", "-uall")
    if not raw:
        return [row(" Git unavailable", DIM)], [row(" —", DIM)]
    records = iter(raw.split("\0"))
    branch = next(records)[3:]
    ahead = re.search(r"ahead (\d+)", branch)
    behind = re.search(r"behind (\d+)", branch)
    edits = []
    for item in records:
        if not item:
            continue
        status = item[:2].strip()
        if set(status) & {"R", "C"}:
            next(records, None)
        edits.append((status, item[3:]))
    added = sum(s in ("??", "A", "AM") for s, _ in edits)
    deleted = sum("D" in s for s, _ in edits)
    changes = [row(f" {s:2} {file}", RED if "D" in s else GREEN if s == "??" else TEXT)
               for s, file in edits[:8]]
    return [row(" ⎇ " + branch.split("...")[0], TEXT),
            row(f" M {len(edits)-added-deleted}  + {added}  - {deleted}  ↑{ahead[1] if ahead else 0} ↓{behind[1] if behind else 0}")], changes


def today():
    """Count positive usage deltas for local interactive threads on demand."""
    start = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0).timestamp()
    total = 0
    partial = False
    try:
        with sqlite3.connect((CODEX / "state_5.sqlite").as_uri() + "?mode=ro",
                             uri=True, timeout=.1) as db:
            paths = db.execute("SELECT DISTINCT rollout_path FROM threads WHERE updated_at>=? "
                               "AND source IN ('cli','vscode')", (start,)).fetchall()
        for (filename,) in paths:
            path = Path(filename).resolve()
            if not path.is_relative_to((CODEX / "sessions").resolve()) or not path.is_file():
                partial = True
                continue
            previous = 0
            with path.open("rb") as f:
                for line in f:
                    if b'"token_count"' not in line:
                        continue
                    try:
                        event = json.loads(line)
                        payload = event["payload"]
                        if payload.get("type") != "token_count" or not payload.get("info"):
                            continue
                        count = payload["info"]["total_token_usage"]["total_tokens"]
                        if datetime.fromisoformat(event["timestamp"]).timestamp() >= start:
                            total += max(0, count - previous)
                        previous = count
                    except (ValueError, TypeError, KeyError, AttributeError):
                        partial = True
        return f" Today (local estimate): {total:,} tokens" + (" (partial)" if partial else "")
    except (sqlite3.Error, OSError):
        return " Daily usage unavailable"


def frame():
    project, changes = git()
    spacious = HEIGHT >= 30
    gap = [""] if spacious else []
    lines = [*buddy.render(AGENT, WIDTH, HEIGHT, int(NOW * (2 if AGENT == "codex" else 4))),
             row(f" {AGENT.upper()}  /  {Path.cwd().name}", GOLD), *project, *gap,
             section("LOCAL" if AGENT == "claude-cursed" else "USAGE",
                     "Ollama" if AGENT == "claude-cursed" else
                     "left   reset" if AGENT == "codex" else "Claude"), *metrics(), *gap]
    lines.append(section("DEV TOOLS", "This project"))
    for name, status, _, link in tools.health():
        label = {"coderabbit": "CodeRabbit", "semgrep": "Semgrep", "zap": "ZAP",
                 "playwright": "Playwright",
                 "sonarqube": "SonarQube", "skills": "Skills", "local": "Local"}.get(name, name)
        availability, state = tools.display_status(name, status, link)
        color = GREEN if state == "On" else GOLD if state == "..." else DIM
        value = tools.format_state(state) if state == "Failed" else row(state, color)
        gap_width = 2 if WIDTH >= 34 else 1
        state_width = 6 if WIDTH >= 32 else max(3, len(state))
        name_width = WIDTH - 1 - 13 - gap_width - state_width
        if WIDTH < 29 or name_width <= len(label):
            lines.append(row(" " + label))
            name_width = max(0, name_width)
            if WIDTH < 1 + 13 + gap_width + state_width:
                lines.append(row(" " + availability, DIM))
                lines.append(" " + value)
                continue
            label = ""
        lines.append(row(" " + label.ljust(name_width)) +
                     row(availability.rjust(13), TEXT if availability == "Available" else DIM) +
                     " " * (gap_width + state_width - len(state)) + value)
    tasks = tools.state() / "tasks.md"
    todo = tasks.read_text().splitlines() if tasks.exists() else []
    done = sum(t.startswith("- [x]") for t in todo)
    lines += gap + [section("TASKS", f"{done}/{len(todo)}")]
    if not todo and spacious:
        lines.append(row("   No open tasks", DIM))
    for task in todo[:min(4, max(0, HEIGHT-len(lines)-4))]:
        checked = task.startswith("- [x]")
        lines.append(row((" ✓ " if checked else " □ ") + task[6:], DIM if checked else TEXT))
    lines += gap + [section("CHANGED")]
    lines.extend(changes or [row("   Working tree clean", DIM)])
    return lines


def paint(lines, clear=False, start=1):
    # Absolute rows cannot scroll the pane if it shrinks mid-frame.
    dots = "." * (1 + int(time.time() * 2) % 3)
    screen = "".join(f"\033[{i};1H{line}\033[K" for i, line in enumerate(lines, start))
    screen = screen.replace(row("...", GOLD), row(dots.ljust(3), GOLD))
    print(screen + ("\033[J" if clear else ""), end="", flush=True)


try:
    lines = metrics() if "--usage" in sys.argv else frame()
except (OSError, ValueError, TypeError, KeyError) as error:
    lines = [row(" Dashboard: " + str(error), RED)]
if "--usage" in sys.argv:
    print("\n".join(lines), flush=True)
    if AGENT == "codex":
        print(today())
else:
    lines = lines[:max(0, HEIGHT-1)]
    lines += [""] * max(0, HEIGHT-len(lines)-1)
    lines.append(row(" Alt+Space  Actions", GOLD))
    paint(lines, clear=True)
    if "--animate" in sys.argv and AGENT.startswith("claude") and sys.stdout.isatty():
        size = os.get_terminal_size()
        connecting = [(i, line) for i, line in enumerate(lines, 1) if row("...", GOLD) in line]
        for _ in range(7):
            time.sleep(.25)
            if os.get_terminal_size() != size:
                break
            art = buddy.render(AGENT, WIDTH, HEIGHT, int(time.time() * 4))
            paint(art)
            for i, line in connecting:
                paint([line], start=i)
