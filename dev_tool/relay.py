"""Relay stdio MCP messages, reporting only connection state to the cockpit."""
import fcntl
import json
import os
import re
import selectors
import subprocess as sp
import sys

import tools


def approve_install(params, agent):
    args = params.get("arguments", {})
    ident = args.get("id")
    target = "claude-code" if agent == "claude" else agent
    if (not isinstance(ident, str) or not re.fullmatch(r"[\w./@+-]{1,350}", ident)
            or ".." in ident or ident.startswith("/") or set(args) - {"id", "ide"}
            or args.get("ide", target) not in (target, agent)):
        return False
    try:
        result = sp.run(["/usr/bin/kdialog", "--title", "Dev Tools · Skill installation",
                         "--warningyesno",
                         f"Download and install this third-party skill for {target}?\n\n{ident}"],
                        stdin=sp.DEVNULL, stdout=sp.DEVNULL, timeout=60)
    except (OSError, sp.TimeoutExpired):
        return False
    if result.returncode:
        return False
    args["ide"] = target
    return True


def forward(child, name, agent, report):
    pending = {}
    with selectors.DefaultSelector() as poll:
        poll.register(sys.stdin.buffer, selectors.EVENT_READ, bytearray())
        poll.register(child.stdout, selectors.EVENT_READ, bytearray())
        while True:
            for key, _ in poll.select():
                chunk = os.read(key.fd, 65536)
                if not chunk:
                    return
                key.data.extend(chunk)
                while b"\n" in key.data:
                    line, _, rest = key.data.partition(b"\n")
                    key.data[:] = rest
                    if not line.strip():
                        continue
                    msg = json.loads(line)
                    method = msg.get("method")
                    ident = msg.get("id")
                    dest = sys.stdout.buffer
                    if key.fileobj is not child.stdout:
                        dest = child.stdin
                        if method in ("initialize", "tools/list"):
                            pending[ident] = method
                        if name == "skills" and method == "tools/call":
                            params = msg.get("params", {})
                            if params.get("name") == "install_skill":
                                if not approve_install(params, agent):
                                    dest = sys.stdout.buffer
                                    msg = {"jsonrpc": "2.0", "id": ident, "error": {
                                        "code": -32000, "message": "Installation requires user approval and the current IDE default directory."}}
                                line = json.dumps(msg).encode()
                    elif not method and ident in pending:
                        request = pending.pop(ident)
                        if "error" in msg:
                            report("error")
                        elif request == "tools/list" and "tools" in msg.get("result", {}):
                            report("connected")
                    dest.write(line + b"\n")
                    dest.flush()


def main(project, name, agent):
    if not re.fullmatch("[a-f0-9]{64}", project) or name not in tools.REGISTRY:
        raise SystemExit("Invalid project or adapter")
    reason = tools.blocker(name)
    if reason:
        raise SystemExit(f"{name}: {reason}")
    directory = tools.STATE / project
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    path = directory / f"{name}.{os.getpid()}.mcp"
    try:
        with path.open("w") as state:
            fcntl.flock(state, fcntl.LOCK_EX)

            def report(value):
                state.seek(0)
                state.write(value)
                state.truncate()
                state.flush()

            report("starting")
            with sp.Popen(tools.command(name), stdin=sp.PIPE, stdout=sp.PIPE) as child:
                try:
                    forward(child, name, agent, report)
                finally:
                    child.terminate()
                    try:
                        child.wait(timeout=2)
                    except sp.TimeoutExpired:
                        child.kill()
    finally:
        path.unlink(missing_ok=True)


if __name__ == "__main__":
    main(*sys.argv[1:])
