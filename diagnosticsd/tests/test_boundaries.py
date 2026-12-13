import os
from unittest.mock import Mock
import unittest
from unittest.mock import patch

from diagnosticsd.__main__ import ensure_unprivileged
from diagnosticsd.api import DiagnosticsServer, DiagnosticsHandler


class BoundaryTests(unittest.TestCase):
    def test_daemon_refuses_root(self):
        with patch.object(os, "geteuid", return_value=0):
            with self.assertRaises(SystemExit):
                ensure_unprivileged()

    def test_read_routes(self):
        handler = Mock()
        service = handler.server.service
        for path, expected in [
            ("/health", service.health_payload.return_value),
            ("/findings", {"findings": service.findings_payload.return_value}),
            ("/history?limit=5", {"history": service.history_payload.return_value}),
            ("/snapshot", service.snapshot_payload.return_value),
        ]:
            handler.path = path
            DiagnosticsHandler.do_GET(handler)
            handler._json.assert_called_with(200, expected)
        service.history_payload.assert_called_once_with(5)

    def test_api_rejects_non_local_bind(self):
        with self.assertRaisesRegex(ValueError, "localhost"):
            DiagnosticsServer(("0.0.0.0", 0), object())


if __name__ == "__main__":
    unittest.main()
