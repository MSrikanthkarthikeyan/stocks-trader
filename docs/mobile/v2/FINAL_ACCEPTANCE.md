# Final Acceptance Report — TradeCore 2.0.1 (`v2.0.1+3`)

- **Branch**: `feature/tradecore-v2` (pushed to `origin/feature/tradecore-v2`; `main` untouched)
- **Hosted Backend URL**: `https://tradecore-mobile-api.onrender.com`
- **Emulator**: `liferelay_api36_ps16k` (`sdk_gphone16k_x86_64`, Android 16 / API 36, WHPX)
- **Date**: 2026-12-21

## Honest Readiness Classification
| Dimension | Status |
|---|---|
| `IMPLEMENTED` | **YES** (structured Gemini research + Markdown stripping + conversation context, midnight-teal theme, DonutAllocationChart, touch-scrub LineSeriesChart, RsiChart sub-panel, SMA/Vol/Sharpe/TotalReturn, SQLite v2 `research_history`, fail-closed `_PUBLIC_ALLOWLIST`, `X-Request-ID`, GitHub Actions CI) |
| `AUTOMATED TESTS PASSED` | **YES** (`14/14` Python backend including allowlist & AI formatting, `node --check static/app.js`, `DB_INTEGRITY_MATCH: YES`, `flutter analyze` 0 issues, `13/13` Flutter unit/widget tests) |
| `EMULATOR VERIFIED` | **YES (`v2.0.1+3`)** — in-place upgrade (`adb install -r`) preserved cached NSE data (`ADANIENT`, `HAL`, `AMBUJACEM`, `46 cached`), midnight-teal dark mode & `RSI (14)` sub-panel verified visually with zero crashes (`release/screenshots/v2_0_1/`) |
| `PHYSICAL DEVICE VERIFIED` | **v1.0.0+1 YES (by owner) / v2.0.1+3 PENDING** |
| `HOSTED CONNECTIVITY VERIFIED` | **YES** (live Render HTTPS verified on `v1.0.0+1` & `v2.0.1+3` build configured against `https://tradecore-mobile-api.onrender.com`; redeploy `tradecore-mobile-api` on Render to activate the new `_PUBLIC_ALLOWLIST` + `assistant.py` formatting fixes server-side) |
| `RELEASE PACKAGED` | **YES (debug-signed)** — `release/artifacts/tradecore-v2.0.1+3-hosted-release.{apk,aab}` |
| `PUBLIC DISTRIBUTION CLEARED` | **NO (BLOCKED)** — requires production upload keystore, hosted privacy policy URL, NSE Data & Analytics Ltd. licensing, and SEBI RA/IA review |

## V2.0.1+3 Artifacts (`release/artifacts/`, Git-ignored)
| File | Size | SHA-256 |
|---|---|---|
| `tradecore-v2.0.1+3-hosted-release.apk` | `58,710,396` bytes (`56.0 MB`) | `27E2BB19482DB9F763E2DC6992B17F9C43E83E6CE3C27A1F71F714942C6DACE3` |
| `tradecore-v2.0.1+3-hosted-release.aab` | `58,141,402` bytes (`55.4 MB`) | `AD449D36F3DBCF2D121E712A6699E618BA58ACD71790339D00253326FC02F215` |
| `SHA256SUMS-v2.0.1.txt` | checksums | — |

## Upgrade Safety & Screenshots
- Same `applicationId` (`com.northern.tradecore`) and additive SQLite `schemaVersion = 2` migration (`research_history`) — verified in-place via `adb install -r` with zero data loss.
- Screenshots: `release/screenshots/v2_0_1/01_home_live.png`, `release/screenshots/v2_0_1/02_backtest_rsi.png`.
