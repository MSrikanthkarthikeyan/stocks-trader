import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from fastapi.testclient import TestClient


class MobileGatewayModeTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.db_path = Path(self._tmp.name) / "test_gateway.db"

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def test_public_mode_allowlist_headers_and_rate_limits(self) -> None:
        env = {
            "MOBILE_PUBLIC_MODE": "1",
            "DISABLE_WORKERS": "1",
            "TRADING_DB_PATH": str(self.db_path),
            "RATE_LIMIT_PER_MIN": "5",
            "AI_RATE_LIMIT_PER_MIN": "2",
        }
        with mock.patch.dict(os.environ, env, clear=False):
            import importlib
            import backend.main as main_mod

            importlib.reload(main_mod)
            client = TestClient(main_mod.app)

            # Root returns JSON service banner + correlation ID header
            r_root = client.get("/")
            self.assertEqual(r_root.status_code, 200)
            self.assertEqual(r_root.json()["mode"], "public")
            self.assertTrue(r_root.headers.get("x-request-id"))
            self.assertIsNotNone(r_root.headers.get("x-response-time-ms"))

            # Fail-closed: legacy private, write, static, and arbitrary tool-call routes return 403
            for path in (
                "/api/portfolio/holdings",
                "/api/portfolio/summary",
                "/api/trades",
                "/api/risk",
                "/api/market/refresh",
                "/api/market/tool-call",
                "/api/signals/refresh",
                "/static/app.js",
            ):
                res = client.get(path)
                self.assertEqual(res.status_code, 403, f"Expected 403 for {path}, got {res.status_code}")

            # Rate limiting returns 429 on repeated /api/ calls
            codes = [client.get("/api/market/quotes").status_code for _ in range(7)]
            self.assertIn(429, codes)

        # Restore default web mode so other tests stay isolated
        with mock.patch.dict(os.environ, {"MOBILE_PUBLIC_MODE": "0", "DISABLE_WORKERS": "1"}, clear=False):
            import importlib
            import backend.main as main_mod

            importlib.reload(main_mod)


if __name__ == "__main__":
    unittest.main()
