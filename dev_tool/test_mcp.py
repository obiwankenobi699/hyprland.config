"""Run with /usr/bin/python3 -B dev_tool/test_mcp.py."""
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
        with patch("tools.sonar_state", return_value="stopped"), patch("relay.sp.Popen") as start:
            with self.assertRaisesRegex(SystemExit, "manually"):
                relay.main("0" * 64, "sonarqube", "codex")
            start.assert_not_called()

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
        with tempfile.TemporaryDirectory() as directory, patch.dict(os.environ, XDG_STATE_HOME=directory):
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
