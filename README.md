# CricPulse — Live Broadcast Cricket Scoreboard

A real-time cricket scoreboard built with both a **native Flutter Android app** and a **React + Vite broadcast web app**, synced live through a shared database (`cricpulse-db`).

## Features
- **Live Broadcast UI**: Stadium night dark theme, dynamic team jersey colors with automatic high-contrast text, pulsing `LIVE` badge, condensed tabular score numerals, **CRR / RRR / Projected Score / Partnership**, momentum bar, crease matchup strip, **This Over** ball tape, and animated `FOUR! / SIX! / WICKET!` flashes.
- **Public Viewing + Creator Scoring**: Anyone can watch live matches immediately. Match creators sign in with Google to launch matches, add/edit custom team names & squads, and push ball-by-ball updates.
- **Haptic Tactile Scorer Deck**: `0–6`, `WD`, `NB`, `BYE`, `LB` (with additional runs picker), `WICKET` dismissal picker, `Swap Strike`, `Undo Ball`, `Players`, `Manual Score Adjust`, `Start 2nd Innings`, and `End Match`.
- **Analytics & Scorecards**: Over-by-over **Run Worm** curve, **Manhattan** bar chart, full batting & bowling tables (including maidens, economy, strike rate, extras, Fall of Wickets), and filterable ball-by-ball commentary.
- **Reusable Custom Teams**: Save team names, short codes, jersey colors, home grounds, and player rosters.
- **Hardened Security Rules**: Independently audited `firestore.rules` (4/5) with validated `/matches/{matchId}/balls/{ballId}` subcollection, canonical `i[12]_XXXX` ball IDs, append/undo-only ball history, non-email public `ownerName`, bounded player lists, and monotonic timestamps.

## Repository Structure
- `src/`, `index.html`, `server.js`, `package.json` — React 19 + Vite + Express broadcast web app
- `cricpulse_app/` — Standalone native Flutter Android app (`com.cricpulse.app`)
- `firestore.rules` — Firestore Enterprise security rules
- `firebase-blueprint.json` — Data model schema blueprint

## Web App Setup
```bash
npm install
npm run typecheck
npm run build
npm start
```
The production server serves `./dist` on `PORT` (default `8080`) and exposes `/api/health`.

## Android APK Build
```bash
cd cricpulse_app
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

### Android Release Signing Note
Release signing keystores (`*.jks`, `key.properties`) are **intentionally excluded** from this repository for security. If no local `key.properties` is present at the configured path, Gradle falls back to debug signing so the project builds cleanly.
