# Runtime Verification Report — Android Emulator (Phase II)

- **Device / Emulator**: `liferelay_api36_ps16k` (`emulator-5554`)
- **Model / Android / API**: `sdk_gphone16k_x86_64`, Android **16** (API **36**), `1080x2400`, `420 dpi`
- **Renderer**: Impeller (OpenGLES)
- **Hardware Acceleration**: WHPX (`accel: 0`)
- **Installed Binary**: `release/artifacts/tradecore-v1.0.0+1-public-educational-release.apk` (`58,857,808` bytes, SHA-256 `020DCAD54331A758863EBCDEE44B35C1EB303A381142A3232C8F192C9C6F6D00`)
- **Portability Mode**: `adb reverse --remove-all` verified; zero connection to development PC required for local/demo workflows.

## Screenshots Captured
- **Round 1 (Baseline)**: `release/screenshots/round1/` (`01_onboarding.png` through `10_home_dark.png`, including `07_backtest_demo.png` candlesticks and `08_journal.png`)
- **Round 3 (Final After Fixes)**: `release/screenshots/final/` (`01_onboarding.png`, `02_home_demo.png`, `03_discover.png`, `04_portfolio.png`, `05_journal.png`)

## Walkthrough Results
| Workflow | Status | Evidence |
|---|---|---|
| Clean install & launch | **PASS** | `adb install` Success; zero crashes in `logcat` after `BUG-001` fix |
| Onboarding & Demo fixture opt-in | **PASS** | `final/01_onboarding.png` → `final/02_home_demo.png` |
| Home market pulse, breadth, demo banner | **PASS** | `NIFTY 50: 24,312.45`, `NIFTY BANK: 52,184.10`, `▲ 9 / ▼ 6` |
| Discover tabs, search bar, watch toggles | **PASS** | `final/03_discover.png` (emerald chip, tabular INR prices & volume) |
| Portfolio empty state (no misleading P&L) | **PASS** | `final/04_portfolio.png` (`—` muted for Current Value & MTM) |
| Research educational gating & prompt chips | **PASS** | `round1/05_research.png` (directional BUY/SELL/HOLD gated off) |
| More hub navigation & settings | **PASS** | `round1/06_more.png` |
| Backtest Lab Demo CSV candlesticks & metrics | **PASS** | `round1/07_backtest_demo.png` (RSI 54.6, ATR 30.54, EMA 9/20, VWAP) |
| Paper Journal metrics & FAB | **PASS** | `final/05_journal.png` (crisp emerald FAB, `PAPER ONLY` pill) |
