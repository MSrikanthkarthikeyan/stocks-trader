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

                # Authoritative registry coverage (>= 2,000 NSE-listed equities)
                from backend.instruments import registry as reg
                all_items = reg.get_all()
                self.assertGreaterEqual(len(all_items), 2000)

                # 50 random equities outside Nifty 50/100 searchable by symbol AND company name
                import random
                bundled = set(main_mod.load_universe("nifty50")) | set(main_mod.load_universe("nifty100"))
                outside = [m for s, m in all_items.items() if s not in bundled and len(m["name"]) >= 6]
                self.assertGreaterEqual(len(outside), 50)
                rng = random.Random(42)
                for meta in rng.sample(outside, 50):
                    sym_hits = reg.search(meta["symbol"], limit=5)
                    self.assertTrue(sym_hits and sym_hits[0]["symbol"] == meta["symbol"], meta["symbol"])
                    # Search by first significant word/substring of company name
                    name_frag = meta["name"].split()[0][:10]
                    if len(name_frag) >= 3:
                        name_hits = reg.search(name_frag, limit=50)
                        self.assertTrue(len(name_hits) > 0, f"No match for name fragment {name_frag!r} ({meta['symbol']})")

                # Authoritative instrument lookup endpoint
                r_inst = client.get("/api/v2/market/instruments/YESBANK?hydrate=false")
                self.assertEqual(r_inst.status_code, 200)
                self.assertEqual(r_inst.json()["isin"], "INE528G01035")

                # Invalid symbols MUST NOT be fabricated as valid NSE securities
                for bad in ("NOTAREALSYMBOL", "CUSTOMSYM", "ZZZINVALID99"):
                    res = client.get(f"/api/v2/market/search?q={bad}&hydrate=false")
                    self.assertEqual(res.status_code, 200)
                    self.assertEqual(res.json()["count"], 0)
                    self.assertEqual(client.get(f"/api/v2/market/instruments/{bad}?hydrate=false").status_code, 404)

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
