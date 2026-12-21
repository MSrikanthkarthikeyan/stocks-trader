# TradeCore Mobile Architecture

## Overview
Standalone Flutter 3.50.3 / Dart 3.14.3 Android application (`com.northern.tradecore`) inside `mobile/`.
It preserves the existing FastAPI + static web application completely intact and introduces **zero** new dependencies for the Python Render service.

## Layering
- `lib/core/config/` — Build-time environment flags (`API_BASE_URL`, `DATA_POLICY_MODE`, `APP_ENV`). Release builds enforce HTTPS and never default to localhost/private endpoints.
- `lib/core/theme/` — Editorial finance Material 3 design system (light warm neutral & dark slate ink), semantic gain/loss/warning/info tokens, tabular numerals (`FontFeature.tabularFigures`).
- `lib/core/formatting/` — `en_IN` INR currency grouping, compact volume formatting, UTC-to-IST (`Asia/Kolkata`) timestamps, relative freshness labels, NSE standard market session indicator.
- `lib/core/models/` — Immutable typed DTOs matching the existing FastAPI JSON contracts.
- `lib/core/storage/` — On-device SQLite (`sqlite3`) sandbox database (`tradecore_local.db`, versioned schema `v1`) storing holdings, watchlist, paper trade ledger, risk settings, quote cache, and quote snapshots. Includes duplicate-safe JSON backup export/import and full local data wipe.
- `lib/core/network/` — Typed HTTP adapter (`ApiClient`) with timeout, single-flight GET deduplication, and explicit error classification (`notConfigured`, `offline`, `timeout`, `serverWarming`, `providerUnavailable`, `httpError`, `malformed`). Never calls legacy mutable personal portfolio/journal endpoints.
- `lib/core/analysis/` — Pure Dart port of `backend/analysis.py` (`QuantEngine`): strict OHLCV CSV parser, EMA 9/20/50/200, RSI 14, MACD, Bollinger Bands, ATR 14, VWAP, support/resistance, trend, breakout, and deterministic long-only EMA 9/20 crossover backtester with 1% stop & 0.10% round-trip cost.
- `lib/core/state/` — Riverpod 3 `Notifier` providers.
- `lib/core/widgets/` — Shared accessible UI components and `CustomPainter` charts (`LineSeriesChart`, `CandleChart`, `AllocationBar`).
- `lib/features/` — Disjoint vertical feature modules: `onboarding`, `market`, `screener`, `portfolio`, `research`, `simulation`, `settings`.

## Security & Data Separation
- Personal data lives strictly inside the Android app sandbox (`allowBackup=false`, `fullBackupContent=false`).
- Cleartext traffic is denied globally in release (`network_security_config.xml`); loopback (`10.0.2.2`, `127.0.0.1`, `localhost`) is allowed only in `debug` builds.
- Gemini API keys remain server-side only; zero secrets are compiled into the APK/AAB.
- Two distribution policy modes: `public_educational` (default, hides directional BUY/SELL/HOLD labels) and `private_research` (explicitly toggled only for authorized private use).
