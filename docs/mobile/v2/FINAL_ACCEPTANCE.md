# Final Acceptance Report — TradeCore 2.0 (`v2.0.0+2`)

- **Branch**: `feature/tradecore-v2` (branched from `feature/mobile-app` `5aa77d8`; `main` untouched)
- **Hosted Backend URL**: `https://tradecore-mobile-api.onrender.com`
- **Date**: 2026-12-21

## Honest Readiness Classification
| Dimension | Status |
|---|---|
| `IMPLEMENTED` | **YES** (allowlist + observability, midnight-teal dark theme, DonutAllocationChart, touch-scrub LineSeriesChart, RsiChart sub-panel, SMA/Vol/Sharpe/TotalReturn, SQLite v2 `research_history`, GitHub Actions CI) |
| `AUTOMATED TESTS PASSED` | **YES** (`12/12` Python backend, `node --check static/app.js`, `flutter analyze` 0 issues, `11/11` Flutter unit/widget tests, `DB_INTEGRITY_MATCH: YES`) |
| `EMULATOR VERIFIED` | **v1.0.0+1 YES / v2.0.0+2 NOT RE-RUN** (emulator daemon was stopped on system restart; install `tradecore-v2.0.0+2-hosted-release.apk` in-place to verify visually) |
| `PHYSICAL DEVICE VERIFIED` | **v1.0.0+1 YES (by owner) / v2.0.0+2 PENDING** |
| `HOSTED CONNECTIVITY VERIFIED` | **YES** (`https://tradecore-mobile-api.onrender.com` live; backend allowlist update is ready to push/deploy to Render on owner approval) |
| `RELEASE PACKAGED` | **YES (debug-signed)** — `release/artifacts/tradecore-v2.0.0+2-hosted-release.{apk,aab}` |
| `PUBLIC DISTRIBUTION CLEARED` | **NO (BLOCKED)** — requires production upload keystore, hosted privacy policy URL, NSE Data & Analytics Ltd. licensing, and SEBI RA/IA review |

## V2.0.0+2 Artifacts (`release/artifacts/`, Git-ignored)
| File | Size | SHA-256 |
|---|---|---|
| `tradecore-v2.0.0+2-hosted-release.apk` | `58,694,012` bytes (`56.0 MB`) | `21E480323CB462C88932DFD3C009233C790ACED154BE9FD1FF5F1F8A547B7BF9` |
| `tradecore-v2.0.0+2-hosted-release.aab` | `58,113,225` bytes (`55.4 MB`) | `678B98B9E3AA5D963ADC818F89895020342703222620DA0D1818A2DD4BE70D88` |
| `SHA256SUMS-v2.txt` | checksums | — |

## Upgrade Safety
Same `applicationId` (`com.northern.tradecore`) and additive SQLite `schemaVersion = 2` migration (`CREATE TABLE IF NOT EXISTS research_history`), so installing `v2.0.0+2` preserves all existing holdings, watchlists, paper trades, and settings.
*(Note: moving from debug signing to a future production upload keystore will require an export/restore via **More → Export local backup (JSON)** because Android blocks in-place signature changes.)*
