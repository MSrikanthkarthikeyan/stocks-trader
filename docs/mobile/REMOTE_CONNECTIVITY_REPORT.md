# Remote Connectivity & APK Portability Report (FINAL — HOSTED VERIFIED)

- **Hosted Backend URL**: `https://tradecore-mobile-api.onrender.com` (Render free tier, `render.mobile.yaml`)
- **Release Build Flags**: `APP_ENV=production`, `DATA_POLICY_MODE=public_educational`, `API_BASE_URL=https://tradecore-mobile-api.onrender.com`
- **Hardcoded Secrets / Localhost / `10.0.2.2`**: **NONE** in release builds.
- **Cleartext HTTP Policy**: Globally disabled in release (`network_security_config.xml`).
- **ADB Reverse Forwarding**: Removed (`adb reverse --remove-all`). Local FastAPI backend stopped.

## Hosted Backend Security & Data Verification
| Endpoint | Method | Status | Evidence |
|---|---|---|---|
| `/` | GET | `200` | `{"service":"TradeCore Mobile API Gateway","mode":"public","docs":"/docs"}` |
| `/api/status` | GET | `200` | `NSE MCP connected: true` (`bhavcopy`: 25 tools, `cm-market`: 18 tools, `gemini_configured: true`) |
| `/api/portfolio/holdings` | GET | **`403`** | Blocked (`Legacy private endpoints are disabled in public mobile gateway mode.`) |
| `/api/portfolio/summary` | GET | **`403`** | Blocked |
| `/api/trades` | GET | **`403`** | Blocked |
| `/api/risk` | GET | **`403`** | Blocked |
| `/api/market/quotes` | GET | `200` | 46 real delayed NSE quotes (`stale: false`) |
| `/api/market/breadth` | GET | `200` | Live breadth (`tracked: 46`) |
| `/api/market/overview` | GET | `200` | Live `NIFTY 50` & `NIFTY BANK` |
| `/api/signals` | GET | `200` | `configured: true, advisory_only: true` |

## Emulator End-to-End Live Verification (`emulator-5554`, Android 16 API 36)
- Clean uninstall + install of `release/artifacts/tradecore-v1.0.0+1-hosted-release.apk` (`58,497,360` bytes, SHA-256 `DA326861EACE7AF6C5AC29919D98EB9460AA6893FA8A6002106D8BDB6D5F2CA9`).
- Tapped **Get started** (NOT Demo) → app **auto-loaded live NSE data over HTTPS** in seconds with zero crashes:
  - `release/screenshots/hosted/verified_home_live.png`: `NIFTY 50: 25,570.00 (-0.62%)`, `NIFTY BANK: 63,251.00 (-1.03%)`, `▲ 7 / ▼ 39 (adv / dec · 46 cached)`, `ADANIENT ₹2,281.00 (-4.33%)`.
  - `release/screenshots/hosted/verified_discover_live.png`: `BEL ₹424.75 (+1.38%)`, `EICHERMOT ₹8,437.50 (+0.36%)`, `BAJAJ-AUTO ₹10,352.00 (+0.06%)`, `KOTAKBANK ₹520.80 (+0.03%)`, `BHARTIARTL ₹2,001.50 (-0.05%)`, etc.
- Personal holdings, watchlist, paper trades, and CSV backtests remain strictly in each device's local SQLite sandbox.
