import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from fastapi.testclient import TestClient


class PortfolioAnalyzeV2Tests(unittest.TestCase):
    def test_analyze_rejects_empty_holdings_and_works_in_public_allowlist(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            env = {
                "MOBILE_PUBLIC_MODE": "1",
                "DISABLE_WORKERS": "1",
                "TRADING_DB_PATH": str(Path(tmp) / "pa_test.db"),
                "GEMINI_API_KEY": "",
            }
            with mock.patch.dict(os.environ, env, clear=False):
                import importlib
                import backend.main as main_mod

                importlib.reload(main_mod)
                client = TestClient(main_mod.app)

                # Empty holdings rejected with 422
                r_empty = client.post("/api/v2/portfolio/analyze", json={"holdings": []})
                self.assertEqual(r_empty.status_code, 422)

                # Valid payload reaches handler (not 403) and returns honest 503 when Gemini key absent
                r_nokey = client.post(
                    "/api/v2/portfolio/analyze",
                    json={"holdings": [{"symbol": "RELIANCE", "qty": 5, "avg_buy": 1200}]},
                )
                self.assertEqual(r_nokey.status_code, 503)

            with mock.patch.dict(os.environ, {"MOBILE_PUBLIC_MODE": "0", "DISABLE_WORKERS": "1"}, clear=False):
                import importlib
                import backend.main as main_mod

                importlib.reload(main_mod)


if __name__ == "__main__":
    unittest.main()
