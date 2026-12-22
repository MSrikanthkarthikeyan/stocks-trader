import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from fastapi.testclient import TestClient


class MarketV2DiscoveryTests(unittest.TestCase):
    def test_v2_search_ranking_and_aliases_and_allowlist(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            env = {
                "MOBILE_PUBLIC_MODE": "1",
                "DISABLE_WORKERS": "1",
                "TRADING_DB_PATH": str(Path(tmp) / "v2_test.db"),
            }
            with mock.patch.dict(os.environ, env, clear=False):
                import importlib
                import backend.main as main_mod

                importlib.reload(main_mod)
                client = TestClient(main_mod.app)

                # Alias: zomato -> ETERNAL
                r = client.get("/api/v2/market/search?q=zomato&hydrate=false")
                self.assertEqual(r.status_code, 200)
                syms = [item["symbol"] for item in r.json()["items"]]
                self.assertIn("ETERNAL", syms)

                # Exact symbol ranked first
                r_hal = client.get("/api/v2/market/search?q=HAL&hydrate=false")
                self.assertEqual(r_hal.status_code, 200)
                self.assertEqual(r_hal.json()["items"][0]["symbol"], "HAL")

                # Partial company name match
                r_icici = client.get("/api/v2/market/search?q=icici&hydrate=false")
                self.assertEqual(r_icici.status_code, 200)
                icici_syms = [item["symbol"] for item in r_icici.json()["items"]]
                self.assertIn("ICICIBANK", icici_syms)

                # Popular NSE equities beyond Nifty 50/100 (YESBANK, SUZLON, IRFC) + arbitrary symbol fallback
                for sym in ("YESBANK", "SUZLON", "IRFC", "CUSTOMSYM"):
                    res = client.get(f"/api/v2/market/search?q={sym}&hydrate=false")
                    self.assertEqual(res.status_code, 200)
                    self.assertEqual(res.json()["items"][0]["symbol"], sym)

                # V2 quotes endpoint reports missing honestly without fabricating zeros
                r_q = client.get("/api/v2/market/quotes?symbols=JUBLFOOD,INDIGO&hydrate=false")
                self.assertEqual(r_q.status_code, 200)
                body = r_q.json()
                self.assertEqual(body["requested"], 2)
                self.assertIn("missing", body)

            with mock.patch.dict(os.environ, {"MOBILE_PUBLIC_MODE": "0", "DISABLE_WORKERS": "1"}, clear=False):
                import importlib
                import backend.main as main_mod

                importlib.reload(main_mod)


if __name__ == "__main__":
    unittest.main()
