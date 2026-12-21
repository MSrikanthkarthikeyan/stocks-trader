# Baseline and Repository Isolation Evidence (Gate R0)

- **Recorded**: 2026-12-20
- **Repository Root**: `D:\antigravity-projects\stocks-trader`
- **Remote**: `https://github.com/MSrikanthkarthikeyan/stocks-trader.git`
- **Original Branch**: `cursor/initial-app-setup` (HEAD `607b98c` — "Simplify deployment to single Render service")
- **Mobile Development Branch**: `feature/mobile-app` (branched from `607b98c`)
- **Working Tree at Baseline**: Clean (no uncommitted changes)
- **Worktree**: Single working tree on `feature/mobile-app`; `cursor/initial-app-setup` and `origin/main` untouched.

## Backup Evidence (Legacy SQLite Database)

- **Source**: `data/trading.db` (never modified by mobile app or QA)
- **Method**: Python `sqlite3.Connection.backup()` consistent online backup API
- **Backup Location** (outside Git): `C:\Users\msrik\.gemini\antigravity\brain\4ea44eb2-edce-429c-bd81-03bf66839f9a\scratch\trading.db.baseline.bak`
- **Integrity Check**: `ok`
- **Schema Tables**: `holdings`, `portfolio_analysis`, `quote_snapshots`, `settings`, `signals`, `sqlite_sequence`, `trades`, `watchlist`
- **Baseline Row Counts**: `{"holdings": 1, "portfolio_analysis": 1, "quote_snapshots": 950, "settings": 1, "signals": 1, "trades": 0, "watchlist": 1}`

## Baseline Automated Checks

- `.\.venv\Scripts\python.exe -m unittest discover -s tests -v`: **11/11 PASS** (0.254s)
- `node --check static\app.js`: **PASS** (exit 0)

## Environment & Tooling Inventory

| Tool | Version / Location | Status |
|---|---|---|
| Flutter | 3.50.3 (stable) at `D:\dev\flutter` | READY |
| Dart | 3.14.3 | READY |
| Java (OpenJDK Temurin) | 21.0.13.1 LTS at `D:\dev\jdk` | READY |
| Android SDK | `D:\dev\android-sdk` (platforms 35, 36; build-tools 36.0.0; NDK 28.2.13676358) | READY |
| AVD Emulator | `liferelay_api36_ps16k` (Android API 36) | READY |
| Gradle Home / Pub Cache | `D:\dev\gradle-home`, `D:\dev\pub-cache` | READY |
| Disk Free Space | `C:` 4.7 GB (kept clear), `D:` 154.2 GB (all heavy tooling/builds) | MONITOR `C:` |
| Python | `.venv\Scripts\python.exe` | READY |
| Node.js | `C:\Program Files\nodejs\node.exe` | READY |

## Legacy Route Inventory (`backend/main.py` v0.2.0)

- Web: `GET /`, `GET /static/*`
- Market: `GET /api/status`, `GET /api/market/overview`, `GET /api/market/movers`, `GET /api/market/tools`, `GET /api/market/quotes`, `GET /api/market/breadth`, `POST /api/market/refresh`, `GET /api/market/universe/{name}`, `POST /api/market/tool-call`
- Portfolio: `GET/POST /api/portfolio/holdings`, `PUT/DELETE /api/portfolio/holdings/{symbol}`, `GET/POST /api/portfolio/watchlist`, `DELETE /api/portfolio/watchlist/{symbol}`, `GET /api/portfolio/summary`, `GET /api/portfolio/analysis`
- Signals & AI: `GET /api/signals`, `POST /api/signals/refresh`, `POST /api/assistant/ask`
- Paper Trading: `GET/PUT /api/risk`, `GET/POST /api/trades`, `POST /api/trades/{trade_id}/close`
- Historical CSV: `POST /api/analyze`, `POST /api/backtest`

## Ignore Rules Audited

Updated `.gitignore` (additive only) to ignore `release/`, `mobile/.dart_tool/`, `mobile/build/`, `mobile/android/.gradle/`, `mobile/android/local.properties`, `mobile/android/key.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.apk`, `*.aab`, and `*.log`.

## Shared Backend Change Ledger

| File | Change | Reason | Compatibility |
|---|---|---|---|
| `backend/main.py` | Added optional `TRADING_DB_PATH` env var (default `data/trading.db`) and `DISABLE_WORKERS` env flag (default off) | Enables isolated QA/contract testing against a temp SQLite file without touching `data/trading.db` or starting duplicate NSE pollers | 100% backward-compatible; default behavior unchanged |
