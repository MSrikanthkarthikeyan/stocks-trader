# Privacy Policy — TradeCore (Draft for Hosting)

**Effective Date**: December 20, 2026

TradeCore ("the App") is a local-first equity research, manual portfolio tracker, and paper-trading journal.

## Data Stored On Your Device
- Manual portfolio holdings, quantities, average buy prices, and notes
- Watchlist symbols
- Simulated paper trades and virtual risk settings
- Cached delayed quotes (when connected to a user-configured backend)
- App preferences (theme, privacy mask, optional backend URL)

All of the above records are stored strictly inside the Android application sandbox (`tradecore_local.db`). Android auto-backup is disabled (`allowBackup=false`).

## Data Transmission
- By default, the App operates offline with no account registration and transmits no personal data.
- If you configure an HTTPS backend endpoint and actively request quotes or AI research questions, only the requested market query or question is sent to that server. Your local holdings, watchlist, and paper journal are **not** uploaded automatically.
- If your configured backend has Gemini AI enabled, research questions may be forwarded server-side to Google Gemini. No API keys are stored inside the App.

## Permissions Used
- `INTERNET` — used solely to communicate with your configured HTTPS backend or open HTTPS source links you tap.
- No contacts, location, camera, microphone, or broad storage permissions are requested. Files (CSV/JSON) are accessed only when you choose them through the Android system document picker.

## Data Export & Deletion
- You can export your local records as JSON anytime via **More → Export local backup (JSON)**.
- You can permanently delete all local records anytime via **More → Clear all local data** or by uninstalling the App.

## Contact
*Support contact placeholder — replace with owner email before public Google Play submission.*
