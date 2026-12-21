# TradeCore 2.0 — Changelog

## v2.0.0+2 (`feature/tradecore-v2`)
- **Security**: Upgraded `MOBILE_PUBLIC_MODE=1` in `backend/main.py` from blacklist to fail-closed `_PUBLIC_ALLOWLIST` + `X-Request-ID` & `X-Response-Time-Ms` headers.
- **Design**: Upgraded dark mode to deep midnight-teal palette (`#091418` bg, `#0F2026` surface, `#14C39A` emerald accent, `#F3E7B3` sand highlight).
- **Portfolio**: Replaced stacked allocation bar with `DonutAllocationChart` (centered KPI + legend).
- **Charts**: Added interactive touch/scrub crosshair to `LineSeriesChart` and new `RsiChart` (30/70 bands) sub-panel to `BacktestScreen`.
- **Quant**: Added `SMA 20/50`, `rsiSeries`, `Total Return %`, `Annualized Volatility %`, and `Sharpe (rf=0)` to `QuantEngine`.
- **Research**: Added additive SQLite v2 `research_history` table + expandable history section with Clear action on `ResearchScreen`.
- **DevSecOps**: Added path-filtered `.github/workflows/mobile-ci.yml`.
- **Tests**: 12/12 Python backend tests (expanded allowlist/header/rate-limit coverage), 11/11 Flutter tests (`sma`, `rsiSeries`, `vol`, `sharpe`, `research_history` v2), `node --check static/app.js`, zero lint warnings.
