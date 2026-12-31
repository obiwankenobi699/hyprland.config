"""Relay stdio MCP messages, reporting only connection state to the cockpit."""
import fcntl
import json
import os
import re
import selectors
import signal
import subprocess as sp
import sys
import time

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


def send(stream, **message):
    stream.write(json.dumps({"jsonrpc": "2.0", **message}).encode() + b"\n")
    stream.flush()


def forward(name, agent, report):
    """Keep the client transport open across adapter starts and stops."""
    client = sys.stdout.buffer
    child = None
    initialize = None
    enabled = ready = initialized = listed = False
    pending = {}
    waiting = []
    with selectors.DefaultSelector() as poll:
        poll.register(sys.stdin.buffer, selectors.EVENT_READ, bytearray())

        def notify():
            if initialized and listed:
                send(client, method="notifications/tools/list_changed")

        def stop(status):
            nonlocal child, ready
            if child:
                poll.unregister(child.stdout)
                try:
                    os.killpg(child.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
                try:
                    child.wait(timeout=2)
                except sp.TimeoutExpired:
                    os.killpg(child.pid, signal.SIGKILL)
                    child.wait()
                child.stdin.close()
                child.stdout.close()
                child = None
            ready = False
            report(status)
            for ident in pending:
                send(client, id=ident, error={"code": -32000, "message": f"{name} {status}"})
            pending.clear()
            for ident in waiting:
                send(client, id=ident, result={"tools": []})
            waiting.clear()
            notify()

        def sync():
            nonlocal child, enabled, deadline
            active = name in tools.selected()
            if active == enabled or initialize is None:
                return
            enabled = active
            if not active:
                stop("off")
                return
            if tools.blocker(name):
                report("blocked")
                return
            report("starting")
            child = sp.Popen(tools.command(name), stdin=sp.PIPE, stdout=sp.PIPE,
                             start_new_session=True)
            poll.register(child.stdout, selectors.EVENT_READ, bytearray())
            deadline = time.monotonic() + 85
            send(child.stdin, id="cockpit-init", method="initialize", params=initialize)

        def request(msg):
            nonlocal initialize, initialized, listed
            method = msg.get("method")
            ident = msg.get("id")
            if method == "tools/list":
                listed = True
            if method == "initialize":
                initialize = msg["params"]
                send(client, id=ident, result={
                    "protocolVersion": initialize["protocolVersion"],
                    "capabilities": {"tools": {"listChanged": True}},
                    "serverInfo": {"name": "dev_" + name, "version": "1"}})
                sync()
            elif method == "notifications/initialized":
                initialized = True
            elif method == "ping":
                send(client, id=ident, result={})
            elif method == "tools/list" and not ready:
                if child:
                    waiting.append(ident)
                else:
                    send(client, id=ident, result={"tools": []})
            elif not ready:
                if "id" in msg:
                    send(client, id=ident, error={"code": -32000, "message": f"{name} unavailable"})
            else:
                params = msg.get("params", {})
                if name == "skills" and method == "tools/call" and params.get("name") == "install_skill":
                    if not approve_install(params, agent) or name not in tools.selected():
                        send(client, id=ident, error={"code": -32000, "message": "Installation denied"})
                        return
                if method and "id" in msg:
                    pending[ident] = method
                send(child.stdin, **msg)

        def response(msg):
            nonlocal ready
            ident = msg.get("id")
            if not ready and ident == "cockpit-init" and "method" not in msg:
                if "result" not in msg:
                    stop("error")
                    return
                send(child.stdin, method="notifications/initialized")
                ready = True
                report("refresh")
                for request_id in waiting:
                    pending[request_id] = "tools/list"
                    send(child.stdin, id=request_id, method="tools/list", params={})
                if not waiting:
                    notify()
                waiting.clear()
                return
            if "method" not in msg and pending.pop(ident, None) == "tools/list":
                report("connected" if "tools" in msg.get("result", {}) else "error")
            send(client, **msg)

        deadline = 0
        report("off")
        try:
            while True:
                events = poll.select(0.5)
                try:
                    sync()
                    if child and not ready and time.monotonic() > deadline:
                        stop("error")
                    for key, _ in events:
                        incoming = key.fileobj is sys.stdin.buffer
                        if not incoming and (not child or key.fileobj is not child.stdout):
                            continue
                        chunk = os.read(key.fd, 65536)
                        if not chunk:
                            if incoming:
                                return
                            stop("error")
                            continue
                        key.data.extend(chunk)
                        while b"\n" in key.data:
                            line, _, rest = key.data.partition(b"\n")
                            key.data[:] = rest
                            if line.strip():
                                (request if incoming else response)(json.loads(line))
                            if not incoming and not child:
                                break
                except (OSError, ValueError):
                    stop("error")
        finally:
            initialized = False
            stop("off")


def main(project, name, agent):
    if not re.fullmatch("[a-f0-9]{64}", project) or name not in tools.REGISTRY:
        raise SystemExit("Invalid project or adapter")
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

            forward(name, agent, report)
    finally:
        path.unlink(missing_ok=True)


if __name__ == "__main__":
    main(*sys.argv[1:])
