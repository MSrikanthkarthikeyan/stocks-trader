# Feature Parity Matrix (Web → Android)

| Existing Web Feature | Route / Web Source | Android Mobile Implementation | Status |
|---|---|---|---|
| Overview: NIFTY 50 & BANK NIFTY | `GET /api/market/overview` | `HomeScreen` index cards with freshness pill & IST session | IMPLEMENTED |
| Overview: Tracked breadth | `GET /api/market/breadth` | `HomeScreen` tracked breadth metric tile (explicitly scoped to cache) | IMPLEMENTED |
| Overview: Market movers | `GET /api/market/movers` | `HomeScreen` top movers list sorted by abs % change | IMPLEMENTED |
| Screener: Nifty 50 / 100 / Watchlist / Gainers / Losers / Active | `GET /api/market/universe/*` | `ScreenerScreen` with bundled offline universes, local search, sort sheet, watchlist toggle | IMPLEMENTED |
| Stock detail & quote snapshot history | *(new mobile improvement)* | `StockDetailScreen` with OHLC summary, snapshot line chart (labeled sparse), quick holding action | IMPLEMENTED |
| Portfolio: Manual holdings CRUD & MTM | `holdings` table + `/api/portfolio/summary` | `PortfolioScreen` (local SQLite sandbox), partial valuation never treats missing LTP as zero, allocation bar, concentration, undo delete | IMPLEMENTED |
| Portfolio: Watchlist CRUD | `watchlist` table | `PortfolioScreen` + `ScreenerScreen` + `StockDetailScreen` (idempotent, case-normalized) | IMPLEMENTED |
| Privacy masking | *(new mobile improvement)* | App-wide mask toggle hiding INR portfolio & P&L totals | IMPLEMENTED |
| Signals: Gemini + NSE + RSS cards | `GET /api/signals` | `ResearchScreen` with policy-gated directional badge, clickable HTTPS source links, timestamps & disclaimers | IMPLEMENTED |
| AI Assistant Q&A | `POST /api/assistant/ask` | `ResearchScreen` prompt chips, server-side Gemini gateway, tools-used chips | IMPLEMENTED |
| Paper trading journal & risk sizing | `trades` + `settings` tables | `JournalScreen` (local SQLite ledger), live risk-capped sizing preview, 0.1% fee close calculation, separate from holdings | IMPLEMENTED |
| Technical analysis (OHLCV CSV) | `POST /api/analyze` | `BacktestScreen` (on-device `QuantEngine` + Android document picker + candlestick chart + indicators) | IMPLEMENTED |
| Backtest lab (EMA 9/20 crossover) | `POST /api/backtest` | `BacktestScreen` (on-device deterministic backtester, equity curve, drawdown, trade log, clearly labeled demo CSV) | IMPLEMENTED |
| Local backup export/import & wipe | *(new mobile improvement)* | `MoreScreen` JSON export via Android sharesheet, duplicate-safe preview import, full sandbox wipe | IMPLEMENTED |
| Light / Dark / System theme | *(new mobile improvement)* | `AppTheme` (warm neutral light, slate ink dark) | IMPLEMENTED |
