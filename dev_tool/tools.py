"""Cockpit service controls and project preferences."""
import fcntl
import hashlib
import functools
import json
import os
from pathlib import Path
import shutil
import subprocess as sp
import tempfile

BASE = Path(__file__).resolve().parent
HOME = Path.home()
STATE = Path(os.getenv("XDG_STATE_HOME", HOME / ".local/state")) / "cc-cockpit"
REGISTRY = json.loads((BASE / "servers.json").read_text())
UNIT = "sonarqube.service"
URL = "http://127.0.0.1:9000"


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
        state = json.loads(raw)["status"].lower()
        return "running" if state == "up" else state
    except (ValueError, KeyError, TypeError):
        return "unreachable"


def command(name):
    spec = REGISTRY[name]
    path = spec["command"]
    if path.startswith("./"):
        path = str(BASE / path)
    return [os.path.expanduser(path), *spec["args"]]


def blocker(name, service_status=None):
    if name == "sonarqube":
        if (service_status or sonar_state()) != "running":
            return "Start native SonarQube manually in Dev tools, then reconnect"
        if not Path("/usr/lib/jvm/java-21-openjdk/bin/java").is_file() or not (
                HOME / ".local/share/dev_tool/sonarqube-mcp-server.jar").is_file():
            return "Java 21 or MCP jar missing"
        token = HOME / ".local/share/dev_tool/sonar.token"
        if not os.getenv("SONARQUBE_TOKEN") and not (token.is_file() and token.stat().st_size):
            return "SonarQube token missing"
    if not shutil.which(REGISTRY[name]["cli"]) or not shutil.which(command(name)[0]):
        return "Missing executable, check Dev tools setup"
    return ""


def connection(name, enabled):
    if name == "zap":
        return "manual"
    if name == "coderabbit":
        return "hosted" if enabled else "off"
    # A live relay holds an exclusive lock. Ignore stale files after crashes.
    result = "pending" if enabled else "off"
    for path in state().glob(f"{name}.*.mcp"):
        try:
            with path.open() as handle:
                try:
                    fcntl.flock(handle, fcntl.LOCK_SH | fcntl.LOCK_NB)
                except BlockingIOError:
                    status = handle.read(16)
                    if status == "connected":
                        return status
                    if status:
                        result = status
        except OSError:
            continue
    return result


def health():
    names = selected()
    for name, spec in REGISTRY.items():
        available = shutil.which(spec["cli"])
        status = "available" if available else "missing"
        if name == "sonarqube":
            status = sonar_state()
        elif name in ("skills", "playwright") and not shutil.which(command(name)[0]):
            status = "missing"
        elif name == "coderabbit":
            status = "CLI ready" if available else "CLI missing"
        elif name == "zap" and available:
            status = "open" if output("pgrep", "-u", str(os.getuid()), "-f", "zap-[0-9.]+.jar") else "closed"
        elif name in ("semgrep", "k6") and available:
            status = "running" if output("pgrep", "-u", str(os.getuid()), "-x", name) else "available"
        link = connection(name, name in names)
        if name == "sonarqube" and link != "off" and status != "running":
            link = "blocked"
        elif link == "pending" and blocker(name, status):
            link = "blocked"
        yield name, status, name in names, link


def pick(items, prompt):
    result = sp.run(["fzf", "--reverse", "--border", "--prompt", prompt + " > "],
                    input="\n".join(items), text=True, stdout=sp.PIPE)
    return result.stdout.rstrip("\n")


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
        print("Starting SonarQube. Stop it manually from this menu when finished.")
    elif input("Stop shared SonarQube for all projects? [y/N] ").lower() == "y":
        sp.run(["sudo", "systemctl", "stop", UNIT], check=True)


def menu():
    while True:
        rows = list(health())
        actions = [f"{'[x]' if enabled else '[ ]'} {name:<12} {status:<12} MCP {link}"
                   for name, status, enabled, link in rows if name != "zap"]
        actions += ["Start SonarQube", "Stop SonarQube", "Open SonarQube", "Open ZAP",
                    "CodeRabbit CLI auth status", "Preview local skills", "Done"]
        if not shutil.which(command("playwright")[0]):
            actions.insert(-1, "Install Playwright MCP")
        zap = next(status for name, status, _, _ in rows if name == "zap")
        actions[actions.index("Open ZAP")] = "Open ZAP · " + zap
        choice = pick(actions, "MCP next launch / services")
        if choice in ("", "Done"):
            return
        if choice.startswith("["):
            name = choice[4:].split()[0]
            save(profile(), sorted(set(selected()) ^ {name}))
        elif choice == "Install Playwright MCP":
            package = "@playwright/mcp@0.0.88"
            if input(f"Install {package} privately with npm? [y/N] ").lower() == "y":
                sp.run(["npm", "install", "--prefix", HOME / ".local/share/dev_tool/playwright-mcp",
                        "--ignore-scripts", "--save-exact", package], check=True)
        elif choice.startswith(("Start", "Stop")):
            service(choice.split()[0].lower())
            input("Enter to return ")
        elif choice == "Preview local skills":
            local_skills()
        elif choice.startswith("CodeRabbit"):
            sp.run(["coderabbit", "auth", "status"])
            input("Enter to return ")
        else:
            cmd = ["xdg-open", URL] if choice.endswith("SonarQube") else ["zaproxy"]
            sp.Popen(cmd, start_new_session=True, stdin=sp.DEVNULL,
                     stdout=sp.DEVNULL, stderr=sp.DEVNULL)


def skills():
    choice = pick(["Search GitHub catalog (skills-mcp)", "Preview local skills"], "Skills")
    if choice == "Preview local skills":
        return local_skills()
    if not choice:
        return
    catalog = Path(command("skills")[0]).resolve().parent.parent / "data/catalog.json"
    if not catalog.is_file():
        input("Install @gengirish/skills-mcp first. Enter to return ")
        return
    data = json.loads(catalog.read_text())
    choices = {}
    for entry in data["skills"]:
        label = " ".join(entry["description"].split())[:170]
        choices[f'{entry["id"]}  {label}'] = entry["id"]
    selected_id = choices.get(pick(choices, f"Search {len(choices):,} skills"))
    if not selected_id:
        return
    prompt = f"Use dev_skills get_skill to review {json.dumps(selected_id)} for this task: "
    pane = os.getenv("AGENT_PANE")
    if pane and pick(["Insert reference", "Cancel"], "Review via Skills MCP") == "Insert reference":
        insert_reference(pane, prompt)
    elif not pane:
        print(prompt)
        input("Enter to return ")


def insert_reference(pane, prompt):
    if output("tmux", "display-message", "-p", "-t", pane, "#{pane_current_command}") in ("codex", "claude"):
        sp.run(["tmux", "send-keys", "-t", pane, "-l", "--", prompt], check=True)


def local_skills():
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
        insert_reference(pane, f"Use the local skill at {json.dumps(str(path))} for this task: ")
        return
    sp.run(["less", "--", str(path)])
