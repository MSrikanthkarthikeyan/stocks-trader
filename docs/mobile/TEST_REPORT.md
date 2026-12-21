# Test Report — Operation TradeCore (Gate R2)

- **Branch**: `feature/mobile-app` (branched from `607b98c`)
- **Date**: 2026-12-21
- **Environment**: Windows, Flutter 3.50.3 / Dart 3.14.3, OpenJDK 21.0.13.1, Android SDK 36 (`D:\dev`)

## Automated Verification Summary

| Suite | Command | Result | Details |
|---|---|---|---|
| Legacy Python Backend (baseline) | `.venv\Scripts\python.exe -m unittest discover -s tests -v` | **PASS** | 11/11 tests (0.254s) |
| Legacy Python Backend (post-change) | `.venv\Scripts\python.exe -m unittest discover -s tests -v` | **PASS** | 11/11 tests (0.260s) |
| Legacy Web JS Syntax (baseline & post-change) | `node --check static\app.js` | **PASS** | Exit 0 |
| Legacy SQLite DB Integrity | `verify_db.py` vs Gate R0 backup | **PASS** | Exact match across all 7 tables (`holdings: 1, portfolio_analysis: 1, quote_snapshots: 950, settings: 1, signals: 1, trades: 0, watchlist: 1`) |
| Flutter Static Analysis | `flutter analyze` | **PASS** | `No issues found!` (exit 0) |
| Flutter Unit & Widget Tests | `flutter test -r expanded` | **PASS** | 10/10 passed (QuantEngine CSV/indicators/backtest, LocalDb CRUD/valuation/paper-sizing/fee/export-import, onboarding & 5-tab navigation) |
| Release APK Build | `flutter build apk --release --dart-define=APP_ENV=production --dart-define=DATA_POLICY_MODE=public_educational` | **PASS** | 58,677,578 bytes (`56.0 MB`) |
| Release AAB Build | `flutter build appbundle --release --dart-define=APP_ENV=production --dart-define=DATA_POLICY_MODE=public_educational` | **PASS** | 57,878,828 bytes (`55.2 MB`) |

## Defects Caught & Fixed During Verification
1. `file_picker` 13.x API returned `List<PlatformFile>` instead of `FilePickerResult?` → fixed in `backtest_screen.dart` and `more_screen.dart`.
2. `OnboardingScreen` vertical overflow (77px) on short/landscape viewports → replaced non-scrolling `Column`+`Spacer` with `LayoutBuilder` + `SingleChildScrollView` + `ConstrainedBox`.
3. Deprecated `sqlite3` `dispose()` and `RadioListTile.groupValue` / `onChanged` → updated to `close()` and `RadioGroup`.
4. `test/widget_test.dart` migrated from deprecated `package:flutter/material.dart` to `package:material_ui/material_ui.dart`.

## Not Verified / External Blockers
- Live Android emulator runtime smoke test & screenshot capture (`liferelay_api36_ps16k` AVD is installed but was not booted in this run).
- Production release signing (`app-release.apk` / `.aab` use the default local debug signing config until owner supplies an upload keystore).
- Live NSE MCP + Gemini API integration on device (no production HTTPS backend URL configured in this public build).
