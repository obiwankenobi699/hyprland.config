#!/usr/bin/python3
"""Read-only, on-demand skill discovery for local terminal agents."""
import json
from pathlib import Path
import sys

import yaml

HOME = Path.home()
ROOTS = [Path(__file__).resolve().parent / "skills", HOME / ".agents/skills",
         HOME / ".codex/skills", HOME / ".claude/skills", HOME / ".config/opencode/skills"]


def index():
    entries = {}
    for root in ROOTS:
        for path in sorted(root.glob("*/SKILL.md")):
            if path.parent.name.startswith("."):
                continue
            try:
                with path.open() as f:
                    header = f.read(8192).split("---", 2)
                meta = yaml.safe_load(header[1]) if len(header) == 3 else {}
                name = str((meta or {}).get("name") or path.parent.name)
                desc = " ".join(str((meta or {}).get("description", "")).split())
                entries.setdefault(name, (desc[:350], path))
            except (OSError, UnicodeError, yaml.YAMLError, AttributeError):
                continue
    return entries


def lookup(method, args):
    entries = index()
    if method == "get_skill":
        desc, path = entries[args["name"]]
        return {"path": str(path.resolve()), "instructions": path.read_text()}
    query = args.get("query", "").casefold()
    return [{"name": n, "description": desc} for n, (desc, _) in entries.items()
            if query in (n + " " + desc).casefold()]


TOOLS = {"list_skills": ("List installed skill summaries", None),
         "search_skills": ("Search local skills by keyword", "query"),
         "get_skill": ("Read a selected skill by exact name", "name")}


def respond(method, params):
    if method == "initialize":
        version = params.get("protocolVersion")
        return {"protocolVersion": version if version in ("2024-11-05", "2025-03-26",
                "2025-06-18", "2025-11-25") else "2025-11-25",
                "capabilities": {"tools": {}}, "serverInfo": {"name": "local-skills", "version": "1.0"}}
    if method == "ping":
        return {}
    if method == "tools/list":
        result = []
        for name, (desc, arg) in TOOLS.items():
            props = {arg: {"type": "string"}} if arg else {}
            result.append({"name": name, "description": desc, "annotations": {"readOnlyHint": True},
                           "inputSchema": {"type": "object", "properties": props,
                                           "required": list(props), "additionalProperties": False}})
        return {"tools": result}
    if method == "tools/call":
        name = params["name"]
        arg = TOOLS[name][1]
        args = params.get("arguments", {})
        if arg and not isinstance(args.get(arg), str):
            raise ValueError("Invalid argument")
        data = lookup(name, args)
        return {"content": [{"type": "text", "text": json.dumps(data, ensure_ascii=False)}]}
    raise NotImplementedError


def serve():
    for line in sys.stdin:
        reply = {"jsonrpc": "2.0", "id": None}
        try:
            msg = json.loads(line)
            if "id" not in msg:
                continue
            reply["id"] = msg["id"]
            reply["result"] = respond(msg["method"], msg.get("params", {}))
        except NotImplementedError:
            reply["error"] = {"code": -32601, "message": "Unknown method"}
        except (ValueError, KeyError, TypeError, AttributeError, OSError):
            reply["error"] = {"code": -32602, "message": "Invalid request or unavailable skill"}
        print(json.dumps(reply), flush=True)


if __name__ == "__main__":
    serve()
