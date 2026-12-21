# Remote Backend Deployment Guide (`tradecore-mobile-api`)

## Root Cause of Demo-Only Behavior in Release APK
1. **No hosted HTTPS backend exists yet**:
   - `https://stocks-trader.onrender.com/api/status` returned **HTTP 404** (not deployed).
   - `https://stocks-trader-api.onrender.com/api/status` **timed out** (not deployed).
2. **Release builds fail closed by design**: `AppConfig.defaultApiBaseUrl` returns `''` in release builds when `API_BASE_URL` is not passed, so the APK never falls back to `localhost`, `10.0.2.2`, or cleartext HTTP.
3. **No silent demo fallback**: Tapping **Get started** keeps the app in honest offline mode (`No cached quotes yet` / `STALE`). Static demo fixtures appear **only** when the user explicitly taps **Explore with Demo fixtures** or toggles **Demo market fixtures** in **More**.
4. **Legacy backend security gap (now fixed behind opt-in flag)**: `backend/main.py` had no auth on `/api/portfolio/*`, `/api/trades*`, or `/api/risk`, and no rate limiting. Deploying `render.yaml` directly for public mobile traffic would have exposed shared personal records.

## Security Hardening Added (`feature/mobile-app`)
- Added opt-in **`MOBILE_PUBLIC_MODE=1`** middleware in `backend/main.py` (default `0`, so the existing private web app and `render.yaml` behave identically):
  - Returns **HTTP 403** on `/api/portfolio*`, `/api/trades*`, and `/api/risk*`.
  - Returns a JSON service banner on `/` instead of serving the private web UI.
  - Adds sliding-window per-IP rate limiting (`RATE_LIMIT_PER_MIN=60`, `AI_RATE_LIMIT_PER_MIN=10`) returning **HTTP 429** + `Retry-After: 60`.
  - Adds `mobile_public_mode` and `legacy_private_routes_disabled` flags to `/api/status`.
- Added isolated **`render.mobile.yaml`** Blueprint (free tier, `TRADING_DB_PATH=/tmp/tradecore_public.db`, zero personal records, `GEMINI_API_KEY` secret placeholder).
- Verified with `tests/test_mobile_gateway.py` (**12/12** Python tests pass).

## Owner Authorization & Deployment Steps
1. **Review & push** `feature/mobile-app` (or merge into a deployment branch) — *requires explicit owner approval*.
2. In Render Dashboard, create a new Blueprint pointing at **`render.mobile.yaml`** (do **not** overwrite the existing `render.yaml` web service).
3. Add `GEMINI_API_KEY` in the Render service's private **Environment** tab (optional; market endpoints work without it).
4. Wait for Render deploy and verify:
   - `GET https://<your-service>.onrender.com/api/status` → `mobile_public_mode: true`, `legacy_private_routes_disabled: true`.
   - `GET https://<your-service>.onrender.com/api/portfolio/holdings` → **HTTP 403**.
5. Rebuild the release APK/AAB pinned to your HTTPS URL:
   ```powershell
   cd mobile
   flutter build apk --release `
     --dart-define=APP_ENV=production `
     --dart-define=DATA_POLICY_MODE=public_educational `
     --dart-define=API_BASE_URL=https://<your-service>.onrender.com
   flutter build appbundle --release `
     --dart-define=APP_ENV=production `
     --dart-define=DATA_POLICY_MODE=public_educational `
     --dart-define=API_BASE_URL=https://<your-service>.onrender.com
   ```
6. **Compliance Gate**: Public redistribution of NSE MCP data and public directional BUY/SELL/HOLD recommendations remain blocked until written NSE Data & Analytics Ltd. licensing and SEBI RA/IA legal review are cleared.
