# Meeqaf Project Conventions

## Release & Update Batching Policy
- Apply and verify edits on the local web preview (`http://localhost:8080`) first; do **not** bump the app version, build an APK, or publish a new OTA release for every small tweak.
- Only publish a new version (bumping `version` + `build_number`) after ~5 small changes accumulate, when shipping a major impactful feature, or when explicitly requested by the user.

## User-Facing Release Notes & Changelog
- In `version.json` and `web/version.json`, write `release_notes` and `changelog` entries strictly in concise, plain end-user Arabic — never include file names, class/method names, or technical jargon.
- Always prepend each new release to the `changelog` array (newest first) so users who skipped multiple updates automatically see all missed changes.
- Keep Git commits technical as usual; on GitHub Releases, present user-friendly highlights first and keep any technical notes in a separate optional `<details>` section.

## Windows Build & OTA Release Guardrails
- Always run `flutter` / Gradle commands from the ASCII directory junction `C:\meeqaf` (Dart AOT and Gradle fail on Arabic paths on Windows).
- Keep Android `applicationId` (`com.siyaq.siyaq`) and the GitHub repository slug (`siyaq`) unchanged so in-place OTA updates continue working without losing user data.
- Atomic release order: push code -> create draft GitHub Release -> upload `Meeqaf-release.apk` (using forward slashes in `curl.exe`) -> publish release (`draft: false`) -> update and push `version.json` & `web/version.json`.
- Do not modify or commit `.github/workflows/` unless the GitHub token explicitly has `workflow` scope.
