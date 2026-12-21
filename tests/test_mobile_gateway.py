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

    def test_public_mode_blocks_private_routes_and_rate_limits(self) -> None:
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

            # Root returns JSON service banner, not private web app
            r_root = client.get("/")
            self.assertEqual(r_root.status_code, 200)
            self.assertEqual(r_root.json()["mode"], "public")

            # Legacy private/mutable routes are strictly blocked
            for path in ("/api/portfolio/holdings", "/api/portfolio/summary", "/api/trades", "/api/risk"):
                res = client.get(path)
                self.assertEqual(res.status_code, 403, f"Expected 403 for {path}, got {res.status_code}")

            # Rate limiting kicks in on repeated /api/ calls
            codes = [client.get("/api/market/quotes").status_code for _ in range(7)]
            self.assertIn(429, codes)

            # Restore module to default (web mode) so other tests stay isolated
        with mock.patch.dict(os.environ, {"MOBILE_PUBLIC_MODE": "0", "DISABLE_WORKERS": "1"}, clear=False):
            import importlib
            import backend.main as main_mod

            importlib.reload(main_mod)


if __name__ == "__main__":
    unittest.main()
