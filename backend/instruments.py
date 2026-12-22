"""Authoritative NSE equity instrument registry backed by NSE EQUITY_L.csv."""

from __future__ import annotations

import csv
import io
import json
import threading
import time
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

NSE_EQUITY_MASTER_URL = "https://nsearchives.nseindia.com/content/equities/EQUITY_L.csv"
_DEFAULT_SNAPSHOT = Path(__file__).resolve().parent.parent / "data" / "nse_equity_master.json"
_REFRESH_TTL_SECONDS = 86400  # 24 hours
_SCHEMA_VERSION = "nse-equity-master-v1"

# Verified corporate-rename / common-name aliases only (not a stock universe list).
VERIFIED_ALIASES: dict[str, str] = {
    "ZOMATO": "ETERNAL",
    "ONE97": "PAYTM",
    "VODAFONE": "IDEA",
    "DMART": "DMART",
    "INDIGO": "INDIGO",
}


def _parse_equity_csv(raw: str) -> dict[str, dict[str, Any]]:
    reader = csv.DictReader(io.StringIO(raw))
    reverse_aliases: dict[str, list[str]] = {}
    for alias, target in VERIFIED_ALIASES.items():
        if alias != target:
            reverse_aliases.setdefault(target, []).append(alias)

    items: dict[str, dict[str, Any]] = {}
    for row in reader:
        # NSE CSV headers have leading spaces on several columns.
        norm = {k.strip(): (v or "").strip() for k, v in row.items() if k}
        sym = norm.get("SYMBOL", "").upper()
        name = norm.get("NAME OF COMPANY", "")
        if not sym or not name:
            continue
        items[sym] = {
            "symbol": sym,
            "name": name,
            "exchange": "NSE",
            "series": norm.get("SERIES", ""),
            "isin": norm.get("ISIN NUMBER", ""),
            "listing_date": norm.get("DATE OF LISTING", ""),
            "aliases": reverse_aliases.get(sym, []),
        }
    return items


class InstrumentRegistry:
    def __init__(self, snapshot_path: Path = _DEFAULT_SNAPSHOT) -> None:
        self._snapshot_path = snapshot_path
        self._lock = threading.Lock()
        self._items: dict[str, dict[str, Any]] = {}
        self._as_of: str | None = None
        self._source: str = "uninitialized"
        self._last_refresh_attempt: float = 0.0
        self._refreshing = False
        self._load_snapshot()

    def _load_snapshot(self) -> None:
        if not self._snapshot_path.exists():
            return
        try:
            payload = json.loads(self._snapshot_path.read_text(encoding="utf-8"))
            items = payload.get("items")
            if isinstance(items, dict) and items:
                self._items = items
                self._as_of = payload.get("as_of")
                self._source = payload.get("source", NSE_EQUITY_MASTER_URL)
        except Exception:
            pass

    def _save_snapshot(self, items: dict[str, dict[str, Any]], as_of: str) -> None:
        try:
            self._snapshot_path.parent.mkdir(parents=True, exist_ok=True)
            payload = {
                "version": _SCHEMA_VERSION,
                "source": NSE_EQUITY_MASTER_URL,
                "as_of": as_of,
                "count": len(items),
                "items": items,
            }
            tmp_path = self._snapshot_path.with_suffix(".json.tmp")
            tmp_path.write_text(json.dumps(payload, separators=(",", ":")), encoding="utf-8")
            tmp_path.replace(self._snapshot_path)
        except Exception:
            pass

    def refresh(self, timeout: int = 15) -> bool:
        req = urllib.request.Request(NSE_EQUITY_MASTER_URL, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", "replace")
        items = _parse_equity_csv(raw)
        if len(items) < 500:
            raise ValueError(f"Unexpectedly small NSE equity master: {len(items)} rows")
        as_of = datetime.now(timezone.utc).isoformat()
        with self._lock:
            self._items = items
            self._as_of = as_of
            self._source = NSE_EQUITY_MASTER_URL
            self._last_refresh_attempt = time.monotonic()
        self._save_snapshot(items, as_of)
        return True

    def _maybe_refresh_async(self) -> None:
        now = time.monotonic()
        with self._lock:
            if self._refreshing:
                return
            if self._items and (now - self._last_refresh_attempt) < _REFRESH_TTL_SECONDS:
                return
            self._refreshing = True
            self._last_refresh_attempt = now

        def _worker() -> None:
            try:
                self.refresh()
            except Exception:
                pass
            finally:
                with self._lock:
                    self._refreshing = False

        threading.Thread(target=_worker, daemon=True, name="nse-equity-refresh").start()

    def get_all(self) -> dict[str, dict[str, Any]]:
        self._maybe_refresh_async()
        with self._lock:
            return self._items

    def lookup(self, symbol: str) -> dict[str, Any] | None:
        sym = symbol.strip().upper()
        if not sym:
            return None
        sym = VERIFIED_ALIASES.get(sym, sym)
        return self.get_all().get(sym)

    def search(self, query: str = "", limit: int = 20) -> list[dict[str, Any]]:
        q = query.strip().upper()
        bounded = max(1, min(limit, 50))
        all_items = self.get_all()
        if not q:
            return [all_items[k] for k in sorted(all_items.keys())[:bounded]]

        # Resolve exact alias directly to rank it first.
        alias_target = VERIFIED_ALIASES.get(q)
        ranked: list[tuple[int, str, dict[str, Any]]] = []
        for sym, meta in all_items.items():
            name_u = meta["name"].upper()
            aliases_u = [a.upper() for a in meta.get("aliases", [])]
            if sym == q:
                rank = 0
            elif alias_target and sym == alias_target:
                rank = 0
            elif sym.startswith(q):
                rank = 1
            elif any(a == q or q in a for a in aliases_u):
                rank = 2
            elif q in sym:
                rank = 3
            elif q in name_u:
                rank = 4
            else:
                continue
            ranked.append((rank, sym, meta))
        ranked.sort(key=lambda t: (t[0], t[1]))
        return [t[2] for t in ranked[:bounded]]

    def status(self) -> dict[str, Any]:
        with self._lock:
            return {
                "version": _SCHEMA_VERSION,
                "source": self._source,
                "indexed_count": len(self._items),
                "as_of": self._as_of,
            }


registry = InstrumentRegistry()
