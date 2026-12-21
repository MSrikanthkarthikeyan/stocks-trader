# Bug Tracker — Operation TradeCore Phase II

| ID | Severity | Screen / Component | Summary | Root Cause | Status | Verification |
|---|---|---|---|---|---|---|
| **BUG-001** | **P0 (Crash)** | App Startup (`MainActivity`) | App crashed on launch with `ClassNotFoundException: com.northern.tradecore.MainActivity` | `build.gradle.kts` `namespace`/`applicationId` changed to `com.northern.tradecore` while `MainActivity.kt` stayed in `com.northern.tradecore.tradecore` | **FIXED & VERIFIED** | Clean reinstall on `emulator-5554` (Android 16 API 36); zero crashes in `logcat` |
| **BUG-002** | **P2 (Honesty)** | Market Overview (`HomeScreen`) | Backend `as_of` reflects server fetch timestamp while NSE `timeVal` inside `/api/market/overview` is `18-Dec-2026 15:50` | Exchange closes on weekends/after hours while backend refreshes metadata timestamp | **DOCUMENTED** | Tracked in `API_INTEGRATION_MATRIX.md` for future `timeVal` display enhancement |
| **BUG-003** | **P2 (Correctness)** | `PortfolioScreen` | Empty portfolio displayed green `₹0.00` for `UNREALIZED MTM` | Zero check omitted for `totalCount == 0` | **FIXED & VERIFIED** | `release/screenshots/final/04_portfolio.png` shows muted `—` |
| **BUG-004** | **P3 (Visual)** | `ScreenerScreen` | Active `Nifty 50` `ChoiceChip` used dark navy fill instead of brand emerald | Missing custom `ChipThemeData` | **FIXED & VERIFIED** | `release/screenshots/final/03_discover.png` shows cohesive emerald chip |
| **BUG-005** | **P3 (UX)** | `HomeScreen` | `TRACKED BREADTH` tile showed `9 / 6` without `▲` / `▼` labels | Missing directional markers and `adv / dec` caption | **FIXED & VERIFIED** | `release/screenshots/final/02_home_demo.png` shows `▲ 9 / ▼ 6` |
| **BUG-006** | **P3 (Typography)** | `OnboardingScreen` | `1–3 minutes` wrapped awkwardly after the en-dash | Breaking space/dash | **FIXED** | Non-breaking `1\u20133\u00A0minutes` applied |
| **BUG-007** | **P3 (Visual)** | `JournalScreen` | `FloatingActionButton.extended` rendered muddy gray-green | Missing custom `FloatingActionButtonThemeData` | **FIXED & VERIFIED** | `release/screenshots/final/05_journal.png` shows crisp emerald FAB |
