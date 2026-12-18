"""Cockpit service controls and project preferences."""
import hashlib
import functools
import json
import os
from pathlib import Path
import shutil
import subprocess as sp
import tempfile
import time

BASE = Path(__file__).resolve().parent
HOME = Path.home()
STATE = Path(os.getenv("XDG_STATE_HOME", HOME / ".local/state")) / "cc-cockpit"
REGISTRY = json.loads((BASE / "servers.json").read_text())
UNIT = "sonarqube.service"
URL = "http://127.0.0.1:9000"
RUNTIME = Path(os.getenv("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")) / "cc-sonar"



def output(*cmd):
    try:
        return sp.check_output(cmd, text=True, stderr=sp.DEVNULL, timeout=3).strip()
    except (OSError, sp.SubprocessError):
        return ""


@functools.cache
def root():
    return Path(output("git", "rev-parse", "--show-toplevel") or Path.cwd()).resolve()


def key():
    return hashlib.sha256(os.fsencode(root())).hexdigest()


def state():
    return STATE / key()


def profile():
    return BASE / "projects" / f"{key()}.local.json"


def selected():
    path = profile()
    return json.loads((path if path.exists() else path.with_name("default.json")).read_text())


def save(path, data):
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False,
                                     suffix=".local.json") as tmp:
        print(json.dumps(data), file=tmp)
    os.replace(tmp.name, path)


def sonar_state():
    if not Path("/usr/lib/systemd/system/sonarqube.service").exists():
        return "missing"
    status = output("systemctl", "show", UNIT, "-p", "ActiveState", "--value")
    if status != "active":
        return {"inactive": "stopped"}.get(status, status or "unknown")
    try:
        raw = output("curl", "-fsS", "--max-time", "1", URL + "/api/system/status")
        return json.loads(raw)["status"].lower()
    except (ValueError, KeyError, TypeError):
        return "unreachable"


def health():
    names = selected()
    for name, spec in REGISTRY.items():
        available = shutil.which(spec["cli"])
        status = "available" if available else "missing"
        if name == "sonarqube":
            status = sonar_state()
        elif name == "coderabbit":
            status = "CLI ready" if available else "CLI missing"
        elif name == "zap" and available:
            status = "open" if output("pgrep", "-u", str(os.getuid()), "-f", "zap-[0-9.]+.jar") else "closed"
        elif name in ("semgrep", "k6") and available:
            status = "running" if output("pgrep", "-u", str(os.getuid()), "-x", name) else "idle"
        yield name, status, name in names


def pick(items, prompt):
    result = sp.run(["fzf", "--reverse", "--border", "--prompt", prompt + " > "],
                    input="\n".join(items), text=True, stdout=sp.PIPE)
    return result.stdout.rstrip("\n")


def session():
    return output("tmux", "display-message", "-p", "#{pid}:#{session_id}") if os.getenv("TMUX") else ""


def invocation():
    return output("systemctl", "show", UNIT, "-p", "InvocationID", "--value")


def claim():
    if RUNTIME.is_file() and session():
        data = json.loads(RUNTIME.read_text())
        if data["id"] == invocation():
            data["owners"] = sorted(set(data["owners"] + [session()]))
            data.pop("idle", None)
            save(RUNTIME, data)


def idle():
    if not RUNTIME.exists():
        return
    data = json.loads(RUNTIME.read_text())
    if not data["id"] or data["id"] != invocation():
        RUNTIME.unlink(missing_ok=True)
        return
    sessions = output("tmux", "list-sessions", "-F", "#{pid}:#{session_id}").splitlines()
    busy = set(sessions).intersection(data["owners"]) or output(
        "pgrep", "-u", str(os.getuid()), "-f", "[s]onarqube-mcp-server.jar")
    if busy:
        data.pop("idle", None)
    elif time.monotonic() - data.setdefault("idle", time.monotonic()) >= 300:
        if data["id"] == invocation():
            result = sp.run(["systemctl", "--no-ask-password", "stop", UNIT])
            if result.returncode:
                sp.run(["notify-send", "Cockpit", "SonarQube needs manual stop in Dev tools."])
        RUNTIME.unlink(missing_ok=True)
        return
    save(RUNTIME, data)
    sp.run(["systemd-run", "--user", "--quiet", "--collect", "--on-active=30s",
            "--timer-property=AccuracySec=1s", str(BASE / "dev-agent"), "idle-check"], check=True)


def service(action):
    if action == "start":
        if sonar_state() != "stopped":
            print("Start requires an installed, stopped SonarQube service.")
            return
        props = Path("/etc/webapps/sonarqube/sonar.properties").read_text()
        hosts = [s.partition("=")[2].strip() for s in props.splitlines()
                 if s.partition("=")[0].strip() == "sonar.web.host"]
        if hosts[-1:] != ["127.0.0.1"]:
            print("Set sonar.web.host=127.0.0.1 in /etc/webapps/sonarqube/sonar.properties first.")
            return
        sp.run(["sudo", "systemctl", "start", UNIT], check=True)
        if session() and invocation():
            save(RUNTIME, {"id": invocation(), "owners": [session()]})
            idle()
        print("Stop manually if automatic stop requires authentication.")
    elif input("Stop shared SonarQube for all projects? [y/N] ").lower() == "y":
        sp.run(["sudo", "systemctl", "stop", UNIT], check=True)
        RUNTIME.unlink(missing_ok=True)


def menu():
    while True:
        rows = list(health())
        actions = [f"{'[x]' if enabled else '[ ]'} {name:<12} {status}"
                   for name, status, enabled in rows if name != "zap"]
        actions += ["Start SonarQube", "Stop SonarQube", "Open SonarQube", "Open ZAP",
                    "CodeRabbit CLI auth status", "Skills", "Done"]
        zap = next(status for name, status, _ in rows if name == "zap")
        actions[actions.index("Open ZAP")] = "Open ZAP · " + zap
        choice = pick(actions, "MCP next launch / services")
        if choice in ("", "Done"):
            return
        if choice.startswith("["):
            name = choice[4:].split()[0]
            save(profile(), sorted(set(selected()) ^ {name}))
        elif choice.startswith(("Start", "Stop")):
            service(choice.split()[0].lower())
            input("Enter to return ")
        elif choice == "Skills":
            skills()
        elif choice.startswith("CodeRabbit"):
            sp.run(["coderabbit", "auth", "status"])
            input("Enter to return ")
        else:
            cmd = ["xdg-open", URL] if choice.endswith("SonarQube") else ["zaproxy"]
            sp.Popen(cmd, start_new_session=True, stdin=sp.DEVNULL,
                     stdout=sp.DEVNULL, stderr=sp.DEVNULL)


def skills():
    from catalog import index
    entries = index()
    choices = {f"{name}  {desc}": path for name, (desc, path) in entries.items()}
    chosen = pick(choices, "Skill preview")
    if not chosen:
        return
    path = choices[chosen].resolve()
    pane = os.getenv("AGENT_PANE")
    action = pick(["Preview", "Insert reference in agent"], "Skill") if pane else "Preview"
    if not action:
        return
    if action == "Insert reference in agent":
        if output("tmux", "display-message", "-p", "-t", pane, "#{pane_current_command}") in ("codex", "claude"):
            sp.run(["tmux", "send-keys", "-t", pane, "-l", "--",
                    f"Use the local skill at {json.dumps(str(path))} for this task: "], check=True)
            return
    sp.run(["less", "--", str(path)])
