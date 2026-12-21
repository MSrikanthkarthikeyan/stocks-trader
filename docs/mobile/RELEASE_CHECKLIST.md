# Release Checklist & Artifact Manifest

## Status Classification
- **Code & Unit/Widget Tests**: `TESTED` (10/10 Flutter, 11/11 Python, `node --check`, `flutter analyze` clean)
- **Web App Compatibility & Legacy DB**: `TESTED` (zero writes to `data/trading.db`, zero changes to `static/`, `render.yaml`, `requirements.txt`)
- **APK & AAB Binaries**: `TECHNICALLY PACKAGED` (local debug-signed release builds — NOT production-signed)
- **Emulator Runtime / Screenshots**: `UNVERIFIED` (AVD available at `D:\dev\android-avd\liferelay_api36_ps16k`)
- **Public Distribution / Play Store**: `BLOCKED` (pending NSE data rights, SEBI review, hosted privacy policy, and owner upload keystore)

## Packaged Artifacts (`release/artifacts/`, Git-ignored)
| File | Size | SHA-256 |
|---|---|---|
| `tradecore-v1.0.0+1-public-educational-release.apk` | 58,677,578 bytes (56.0 MB) | `62D7E2C7A5B74187DC0BADD700353C1B829357F489C2207E652F07D46E55A172` |
| `tradecore-v1.0.0+1-public-educational-release.aab` | 57,878,828 bytes (55.2 MB) | `F12B0BDF2500FC56D22A236CF777FCFAC66EB3338E886B6A961014A082AB658F` |
| `SHA256SUMS.txt` | checksums | — |

## Build Configuration
- `applicationId`: `com.northern.tradecore`
- `version`: `1.0.0+1`
- `compileSdk` / `targetSdk`: `36` (Android 16)
- `minSdk`: `24`
- `APP_ENV`: `production`
- `DATA_POLICY_MODE`: `public_educational` (directional BUY/SELL/HOLD badges gated off by default)
- `allowBackup`: `false`, `usesCleartextTraffic`: `false`

## Install Steps (Local Sideload Test)
```powershell
D:\dev\android-sdk\platform-tools\adb.exe install -r release\artifacts\tradecore-v1.0.0+1-public-educational-release.apk
```
