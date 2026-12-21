# Data Rights, Regulatory & Google Play Compliance Review

- **Date Checked**: 2026-12-20
- **Overall Public Distribution Status**: **BLOCKED pending data licensing & legal review** (technical build & local testing are READY).

## 1. Google Play Developer Requirements
- **Target API Level**: New apps and app updates must target **Android 16 (API 36)** or higher (enforced since August 31, 2026).
  - *Implementation*: `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24` in `mobile/android/app/build.gradle.kts`.
- **Financial Features Declaration**: Apps offering equity research, portfolio tracking, or paper trading must complete the Financial Features declaration in Play Console.
- **Data Safety Form**: Disclose that personal holdings, watchlists, paper trades, and CSV files stay local on-device. If the user connects a backend for AI research, user-entered questions and relevant market/news context are transmitted to that server and Google Gemini.
- **Privacy Policy**: Draft provided at `docs/mobile/PRIVACY_POLICY.md`; must be hosted on a public HTTPS URL before Play submission.
- **Account Deletion**: No user accounts are created by default in local mode. Full local data deletion is built into **More → Clear all local data**.

## 2. NSE India Data & MCP Terms
- Official NSE terms prohibit copying, storing for retrieval, redistributing, or using NSE web/portal data for commercial products or virtual trading/simulation apps without prior written permission from **NSE Data & Analytics Ltd.**
- Community/public NSE MCP endpoints are strictly for **personal, educational, and learning** use.
- *Implementation Impact*:
  - Public default mode (`DATA_POLICY_MODE=public_educational`) does not embed NSE credentials, never redistributes NSE data inside APK assets (only bundled symbol ticker lists `nifty50.json` / `nifty100.json`), and defaults to offline/local mode until the owner supplies an authorized HTTPS backend URL.
  - Clearly labeled **Demo fixtures** are static illustrative samples for exploring UI flows without live exchange claims.

## 3. SEBI Regulatory Considerations
- Displaying directional BUY/SELL/HOLD recommendations to the public may attract SEBI Research Analyst (RA) or Investment Adviser (IA) obligations depending on monetization, audience, and wording.
- *Implementation Impact*: Directional BUY/SELL/HOLD badges are **gated off** in `public_educational` mode and shown only as factual/educational briefs unless the user explicitly enables `private_research` mode for personal authorized use. No brokerage integration, no order execution, no guaranteed returns.

## 4. Owner Pre-Publish Checklist
1. Secure authorized market data feed/license for any public distribution (NSE Data & Analytics Ltd. or licensed vendor).
2. Obtain qualified legal review of SEBI RA/IA applicability before enabling directional signals publicly.
3. Host `PRIVACY_POLICY.md` at a public HTTPS URL.
4. Enroll in Google Play App Signing and supply a production upload keystore (kept outside Git).
5. Complete Play Console Data Safety, Content Rating, Financial Features, and internal/closed testing track requirements.
