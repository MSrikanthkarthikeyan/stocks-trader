# TradeCore 2.0 — Architecture & Design Decisions

## What Evolved from v1.0.0 → v2.0.0
- **Backend Public Gateway (Fail-Closed Allowlist)**: Replaced the route blacklist in `backend/main.py` with an explicit `_PUBLIC_ALLOWLIST` (`MOBILE_PUBLIC_MODE=1`). Unknown, legacy private (`/api/portfolio*`, `/api/trades*`, `/api/risk*`), static web (`/static/*`), and mutating/arbitrary-tool routes (`/api/market/refresh`, `/api/market/tool-call`, `/api/signals/refresh`) return **HTTP 403**.
- **Observability**: Added lightweight `X-Request-ID` correlation IDs and `X-Response-Time-Ms` response headers across all FastAPI routes (zero paid SaaS overhead).
- **Local Persistence (SQLite v1 → v2)**: Additive `research_history` table in `tradecore_local.db` (`schemaVersion = 2`) with zero destructive changes — existing holdings, watchlist, paper trades, and settings migrate safely in place.
- **Visual Design System**: Deep midnight-teal dark theme (`#091418` / `#0F2026` / `#14C39A` / `#F3E7B3`) inspired by editorial finance references, warm neutral light mode preserved.
- **Data Visualizations**:
  - `DonutAllocationChart` with centered KPI (`Total Value`) and legend dots on `PortfolioScreen`.
  - Interactive touch-scrub crosshair readout on `LineSeriesChart`.
  - `RsiChart` sub-panel with 30/70 reference bands below candlesticks on `BacktestScreen`.
- **Quantitative Engine (`QuantEngine`)**: Added `sma(20/50)`, full `rsiSeries`, `annualizedVolPct`, `totalReturnPct`, and `sharpeApprox` (`rf = 0`, documented assumption).
- **CI/CD**: Added isolated `.github/workflows/mobile-ci.yml` (path-filtered to `mobile/`, `backend/`, `tests/`) without touching `render.yaml` or `render.mobile.yaml`.
