# Remote Connectivity & APK Portability Report

- **Release Configuration**: `APP_ENV=production`, `DATA_POLICY_MODE=public_educational`
- **Hardcoded Secrets / Dev Endpoints in Release**: **NONE** (verified by grep across `mobile/lib/`).
- **Cleartext HTTP Policy**: Disabled globally in release (`network_security_config.xml`); loopback (`10.0.2.2`, `127.0.0.1`, `localhost`) permitted only in `debug` builds.
- **ADB Reverse Forwarding**: Removed (`adb reverse --remove-all`) prior to Round 3 clean install & walkthrough.
- **Offline / Standalone Operation**: Verified — onboarding, demo fixtures, bundled Nifty 50/100 search, local SQLite portfolio/watchlist/paper journal, backup export/import, and CSV OHLCV analysis/backtesting all function with zero connection to the development machine.
- **Remote HTTPS Backend Status**: **NOT DEPLOYED / PENDING OWNER AUTHORIZATION** — the existing Render Blueprint (`render.yaml`) serves the private web app with shared SQLite on ephemeral storage and no public auth layer. Before pointing public mobile clients at a hosted endpoint, deploy an authorized HTTPS read-only market/research backend with rate limits and NSE data rights clearance.
