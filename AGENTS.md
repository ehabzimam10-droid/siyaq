# Meeqaf Project Conventions

## Release & Update Batching Policy
- Apply and verify edits on the local web preview (`http://localhost:8080`) first; do **not** bump the app version, build an APK, or publish a new OTA release for every small tweak.
- Only publish a new version (bumping `version` + `build_number`) after ~5 small changes accumulate, when shipping a major impactful feature, or when explicitly requested by the user.

## Smart QA & Verification Policy
- **Major Releases (e.g. `v2.0.0`, major new modules, UI overhauls):** Run a full comprehensive QA pass covering static analysis (`flutter analyze`), all unit/widget tests (`flutter test`), live E2E browser testing across desktop & narrow mobile viewports, and verification of **BOTH Dark Mode AND Light Mode** in **BOTH Arabic (RTL) AND English (LTR)** — top priority is zero invisible/low-contrast text over glass surfaces and zero viewport overflow.
- **Regular / Incremental Updates:** Test **only** the modified flows, added UI/features, and directly connected screens/providers plus relevant tests & `flutter analyze`, avoiding redundant token spend on unaffected parts.

## Release History, Tours & Changelog Sync
- Every published release entry MUST exist in `lib/features/tours/app_release_registry.dart` matching `pubspec.yaml`'s `version`, with plain end-user AR & EN summaries and interactive visual `TourStep`s whenever visible UI changed.
- In `version.json`, `web/version.json`, and `AppReleaseRegistry`, write release notes strictly in concise, plain end-user language — never include file names, class/method/variable names, JSON field names, or technical jargon, and **NEVER mention developer-only / creator-only features** (such as Creator Inbox, developer AI summary, or internal admin tools) in user-facing update notes.
- Always keep releases ordered properly (chronological oldest -> newest in `AppReleaseRegistry`, newest -> oldest in `version.json` `changelog`) so users who skipped multiple updates get seamless chronological tours and cumulative What's New notes.
- Keep Git commits technical as usual; on GitHub Releases, present user-friendly highlights first and keep any technical notes in a separate optional `<details>` section.

## Feedback Tracking & Google Workspace Sync (`Meeqaf Feedback Log`)
- **Google Account:** `ehab.zimam1@gmail.com` (`AGY_ACCOUNT=ehab.zimam1@gmail.com`)
- **Google Drive Folder (`Meeqaf`):** `1dySPNUZ7ttsTFSnoaibGOGEiX73XG8Q1`
- **Living Feedback Google Doc (`Meeqaf Feedback Log`):** `1a8ZsYN_e62oz_qStcbM3hEKEcSZ2_8MGj1mzsUDpTfM`
- **Living Analytics Google Doc (`Meeqaf Analytics Log`):** `1pK-JX5qUDa8iOtk76bVmlHPhX6rdNgF5J5y8YJRAsbQ`
- **Gmail Label:** `Meeqaf-Feedback`
- **Status Tags (Arabic, used by Gemini & Antigravity):** `[جديد]`, `[قيد العمل]`, `[تم الحل ✅]`, `[مغلق]`
- **Smart Solved-Status Protocol:** Whenever fixing a bug, implementing a requested feature, or addressing feedback tracked in `Meeqaf Feedback Log` (by `#MQ-...` ID or title), ALWAYS:
  1. Update that item in `Meeqaf Feedback Log` via `gdocs mutate sed` from `[جديد]` / `[قيد العمل]` to `[تم الحل ✅]` and fill `ملاحظة الحل:` with a concise Arabic note + version/date.
  2. Update the matching document in Firestore `feedback/{id}` (`status: "resolved"`, `adminReply: ...`) when applicable.
  3. Keep chat replies to the user strictly non-technical (no file paths, function/class names, or programming jargon) per their explicit preference.

## Privacy & Windows Build / OTA Guardrails
- Keep all AI provider API keys and custom endpoints strictly device-local; NEVER include them in cloud sync payloads or `firestore.rules`.
- Always run `flutter` / Gradle commands from the ASCII directory junction `C:\meeqaf` (Dart AOT and Gradle fail on Arabic paths on Windows).
- Keep Android `applicationId` (`com.siyaq.siyaq`) and the GitHub repository slug (`siyaq`) unchanged so in-place OTA updates continue working without losing user data.
- Atomic release order: push code -> create draft GitHub Release -> upload `Meeqaf-release.apk` (using forward slashes in `curl.exe`) -> publish release (`draft: false`) -> update and push `version.json` & `web/version.json`.
- **BOTH** root `version.json` (primary OTA source the APK reads via raw.githubusercontent.com) **AND** `web/version.json` (Vercel fallback) MUST be updated identically in every release. After pushing, verify live: `https://raw.githubusercontent.com/ehabzimam10-droid/siyaq/main/version.json` AND `https://meeqaf.vercel.app/version.json` both show the new `build_number` (raw GitHub caches up to 5 min).
- Any new device-stored setting must be added to cloud sync (`toSyncMap`, `applySyncedSettings`, sync listener, and `firestore.rules` allow-list) unless it is an API key or custom endpoint.
- When deploying `firestore.rules` via `firebase-mcp-server`'s `firebase_deploy`, ALWAYS pass `only: "firestore"` (NEVER `"firestore:rules"`, which silently deploys nothing) and ALWAYS verify the deployed rules live via `firebase_get_security_rules`.
- Do not modify or commit `.github/workflows/` unless the GitHub token explicitly has `workflow` scope.
