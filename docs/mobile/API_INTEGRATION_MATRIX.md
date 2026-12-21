# Live Backend API Integration Matrix (Isolated QA Backend)

- **QA Server**: `http://127.0.0.1:8010` (`TRADING_DB_PATH=...scratch/qa_trading.db`, `DISABLE_WORKERS=1`)
- **Legacy DB Touched**: **NO** (`data/trading.db` verified identical to Gate R0 backup)

| Endpoint | Method | HTTP Status | Observed Response | Mobile Usage |
|---|---|---|---|---|
| `/` | GET | `200` | `16,911` bytes (`Trading Assistant` web UI) | Web-only (preserved) |
| `/api/status` | GET | `200` | `NSE MCP connected: true` (`bhavcopy`: 25 tools, `cm-market`: 18 tools, `gemini_configured`: true) | `ApiClient.fetchStatus()` |
| `/api/market/refresh` | POST | `200` | Warmed `45` real NSE quotes (`stale: false`, e.g., `KOTAKBANK 520.85 +0.38%`) | Server-side poller / QA warm |
| `/api/market/breadth` | GET | `200` | `advances: 26, declines: 19, unchanged: 0, tracked: 45, stale: false` | `ApiClient.fetchBreadth()` |
| `/api/market/overview` | GET | `200` | `NIFTY 50: 25728.55 (+0.27%)`, `NIFTY BANK: 63909.6 (+0.52%)`, `timeVal: "18-Dec-2026 15:50"` | `ApiClient.fetchOverviewIndices()` |
| `/api/market/universe/nifty50` | GET | `200` | 50 symbols JSON | Bundled offline copy in `mobile/assets/universes/` |
| `/api/signals` | GET | `200` | `configured: true, signals: [], advisory_only: true` | `ApiClient.fetchSignals()` (gated in Educational Mode) |
| `/api/portfolio/summary` | GET | `200` | Empty QA DB summary | Not called by public mobile (local SQLite sandbox instead) |
