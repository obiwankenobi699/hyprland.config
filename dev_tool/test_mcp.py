"""Run with /usr/bin/python3 -B dev_tool/test_mcp.py."""
from contextlib import ExitStack
import json
import os
import select
import subprocess as sp
import tempfile
import unittest
from unittest.mock import patch

import relay
import tools


class CockpitTests(unittest.TestCase):
    def test_install_policy(self):
        with patch("relay.sp.run") as dialog:
            for args in ({"target_dir": "/tmp"}, {"ide": "custom"}, {"id": "../outside"}):
                self.assertFalse(relay.approve_install({"arguments": {"id": "test", **args}}, "codex"))
            dialog.assert_not_called()
            params = {"arguments": {"id": "example/skills/test/SKILL.md"}}
            dialog.return_value.returncode = 1
            self.assertFalse(relay.approve_install(params, "codex"))
            dialog.return_value.returncode = 0
            self.assertTrue(relay.approve_install(params, "codex"))
            self.assertEqual(params["arguments"]["ide"], "codex")

    def test_stopped_sonar(self):
        with patch("tools.sonar_state", return_value="stopped"):
            self.assertIn("manually", tools.blocker("sonarqube"))

    def test_display_status(self):
        for link, label in (("off", "Off"), ("connected", "On"), ("still live", "On"),
                            ("pending", "..."), ("starting", "..."), ("refresh", "..."),
                            ("blocked", "Failed"), ("error", "Failed")):
            self.assertEqual(tools.display_status("local", "available", link), ("Available", label))
        self.assertEqual(tools.display_status("k6", "missing", "off"), ("Not available", "Off"))
        self.assertEqual(tools.display_status("coderabbit", "CLI ready", "external"), ("Available", "Off"))
        self.assertEqual(tools.display_status("zap", "open", "manual"), ("Available", "On"))
        self.assertIn("38;2;251;73;52mFailed", tools.format_state("Failed"))

    def test_concurrent_pickers(self):
        with tempfile.TemporaryDirectory() as directory, patch.dict(os.environ, XDG_RUNTIME_DIR=directory):
            tools.set_selection([], toggle="local")
            tools.set_selection([], toggle="local")
            tools.set_selection([], toggle="skills")
            self.assertEqual(tools.selected(), ["local", "skills"])
            tools.set_selection(["local"], toggle="local")
            self.assertEqual(tools.selected(), ["skills"])
            tools.set_selection([])
            self.assertEqual(tools.selected(), [])

    def test_live_global_switch(self):
        with ExitStack() as stack:
            directory = stack.enter_context(tempfile.TemporaryDirectory())
            stack.enter_context(patch.dict(os.environ, XDG_STATE_HOME=directory, XDG_RUNTIME_DIR=directory))
            self.assertEqual(tools.selected(), [])
            clients = []

            def read(client):
                self.assertTrue(select.select([client.stdout], [], [], 5)[0])
                return json.loads(client.stdout.readline())

            def request(client, method, ident=1):
                msg = dict(jsonrpc="2.0", method=method, params={"protocolVersion": "2025-03-26"})
                if ident:
                    msg["id"] = ident
                print(json.dumps(msg), file=client.stdin, flush=True)
                if ident:
                    return read(client)

            for index, agent in enumerate(("codex", "claude")):
                cmd = ["/usr/bin/python3", "-B", str(tools.BASE / "relay.py"), str(index)*64, "local", agent]
                client = stack.enter_context(sp.Popen(cmd, stdin=sp.PIPE, stdout=sp.PIPE, text=True))
                clients.append(client)
                result = request(client, "initialize")["result"]
                self.assertTrue(result["capabilities"]["tools"]["listChanged"])
                request(client, "notifications/initialized", None)
                self.assertEqual(request(client, "tools/list")["result"]["tools"], [])

            for enabled in (True, False, True):
                tools.set_selection(tools.selected(), toggle="local")
                for client in clients:
                    self.assertEqual(read(client)["method"], "notifications/tools/list_changed")
                    self.assertEqual(bool(request(client, "tools/list")["result"]["tools"]), enabled)
                    if not enabled:
                        self.assertIn("error", request(client, "tools/call"))
            with patch.dict(os.environ, XDG_RUNTIME_DIR=directory + "/next-boot"):
                self.assertEqual(tools.selected(), [])

    def test_local(self):
        self.check_adapter("local")

    def test_playwright_install_confirmation(self):
        for answer in ("n", "y"):
            with patch("tools.health", return_value=[("zap", "missing", False, "manual")]), \
                    patch("tools.shutil.which", return_value=None), \
                    patch("tools.pick", side_effect=["Install Playwright MCP", "Done"]) as pick, \
                    patch("builtins.input", return_value=answer), patch("tools.sp.run") as run:
                tools.menu()
                self.assertIn("Install Playwright MCP", pick.call_args.args[0])
                if answer == "y":
                    run.assert_called_once()
                    self.assertEqual(run.call_args.args[0][:2], ["npm", "install"])
                else:
                    run.assert_not_called()

    def test_playwright_missing(self):
        with patch("tools.selected", return_value=["playwright"]), \
                patch("tools.connection", return_value="pending"), \
                patch("tools.shutil.which", side_effect=lambda path: path if path == "node" else None):
            self.assertIn(("playwright", "missing", True, "blocked"), list(tools.health()))

    @unittest.skipIf(tools.blocker("playwright"), "Install Playwright MCP in Dev tools first")
    def test_playwright(self):
        self.check_adapter("playwright")

    @unittest.skipIf(tools.blocker("skills"), "Install the skills-mcp package first")
    def test_catalog(self):
        self.check_adapter("skills")

    def check_adapter(self, name):
        with tempfile.TemporaryDirectory() as directory, patch.dict(os.environ, XDG_STATE_HOME=directory, XDG_RUNTIME_DIR=directory):
            tools.set_selection([name])
            cmd = ["/usr/bin/python3", "-B", str(tools.BASE / "relay.py"), tools.key(), name, "codex"]
            with sp.Popen(cmd, stdin=sp.PIPE, stdout=sp.PIPE, text=True) as server:
                def request(method, params, ident=1):
                    msg = dict(jsonrpc="2.0", method=method, params=params)
                    if ident:
                        msg["id"] = ident
                    print(json.dumps(msg), file=server.stdin, flush=True)
                    if ident:
                        self.assertTrue(select.select([server.stdout], [], [], 10)[0])
                        return json.loads(server.stdout.readline())

                def status():
                    return sp.check_output([tools.BASE / "dev-agent", "status"], text=True)

                try:
                    request("initialize", dict(protocolVersion="2025-03-26", capabilities={},
                                               clientInfo=dict(name="test", version="1")))
                    request("notifications/initialized", {}, None)
                    self.assertNotRegex(status(), rf"(?m)^{name} .*connected")
                    names = {t["name"] for t in request("tools/list", {})["result"]["tools"]}
                    self.assertRegex(status(), rf"(?m)^{name} .*connected")
                    if name == "playwright":
                        self.assertTrue({"browser_navigate", "browser_console_messages"} <= names)
                    else:
                        self.assertTrue({"search_skills", "get_skill"} <= names)
                    if name == "skills":
                        self.assertTrue({"recommend_skills", "list_domains", "install_skill",
                                         "catalog_stats", "list_repos"} <= names)
                        result = request("tools/call", dict(name="catalog_stats", arguments={}))
                        totals = json.loads(result["result"]["content"][0]["text"])["totals"]
                        self.assertGreaterEqual(totals["skills"], 9000)
                        self.assertGreaterEqual(totals["repos"], 11)
                        result = request("tools/call", dict(name="search_skills", arguments={"query": "pdf"}))
                        self.assertIn("SKILL.md", result["result"]["content"][0]["text"])
                        denied = request("tools/call", dict(name="install_skill", arguments={
                            "target_dir": directory, "id": "test"}))
                        self.assertIn("error", denied)
                finally:
                    server.stdin.close()
                    server.wait(timeout=5)
                self.assertNotRegex(status(), rf"(?m)^{name} .*connected")


if __name__ == "__main__":
    unittest.main()
