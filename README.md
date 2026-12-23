# Vela (working title)

A neutral, empty-by-default media hub. Vela ships with no content, no addons, no channels, and no credentials. The user creates an account first, then adds their own sources — starting with Stremio-compatible addon manifest links — and Vela turns them into one library with fast, automatic playback.

> **Status:** M3 (1.2.0). Verified on the Android emulator and the iOS Simulator on this Mac — 21 unit tests plus 2 automated integration tests (first-run addon flow, M3U/Live TV flow) pass on both. Physical iPhone install, EPG/Xtream, and cloud sync are next. $0 spent on development.
> Working title and contact details are placeholders; do a trademark check and legal review before publishing.

## Download (GitHub Releases)

Builds are attached to GitHub Releases: https://github.com/jugentorba/vela/releases

- **Android:** `Vela-1.2.0-m3-android.apk` — release build (dev-signed with the Flutter debug keystore, for sideloading/testing; not a Play Store upload). Enable "Install unknown apps" on the phone and open the APK.
- **iOS:** `Vela-1.2.0-m3-ios-unsigned.ipa` — **unsigned** release build for sideloading/re-signing with your own signing tool/certificate (for example Sideloadly, AltStore, ESign or a signing service). It will not install on a stock iPhone as-is.
- `SHA256SUMS-m3.txt` — checksums for both files.

The app ships empty by design — after installing, create an account, then add your own addon manifest URL or M3U playlist link on the onboarding screen.

## What works in M3

### Account first

- **Login gate before onboarding** — first launch opens "Create your account" (name optional, email, password ≥ 8 chars). After creating the account, onboarding asks for a source.
- **Stays signed in** — you do NOT re-enter the password each time you open the app. The session is remembered on the device, so closing and reopening Vela goes straight to Home. The "Welcome back" sign-in screen appears only after you explicitly **Sign out** (Settings → Account) or delete the account.
- **Local-first prototype account** — stored on this device only; the password is stored only as a salted PBKDF2-HMAC-SHA256 hash (20,000 iterations). There is no server yet; encrypted cloud sync is a later milestone. This is not server authentication.
- **Settings → Account** — profile card, Edit display name, Sign out, Delete account & local data (confirmation dialog; clears account, sources, library, history, progress, settings and onboarding).
- **Home avatar** shows the account's initial.

### Sources and browsing

- Onboarding with four source cards (Addon link and M3U playlist active; Xtream and Local files marked Soon) and a required rights confirmation before adding a source.
- M3U playlist source: add an M3U/M3U8 link (optional name) with a rights checkbox; validate and parse channels; enable/disable/remove in Settings. If your only source is an M3U playlist, the app opens on Live TV after onboarding.
- Add addon by manifest URL, validate, enable/disable, remove. URL normalization handles links ending in `/manifest.json`. No bundled addons, no directory, no suggested sources.
- Addon engine: manifest parsing (string and object resources), catalogs (with optional `search` extra), metadata, streams, subtitles. Requests go directly from the device to the user's addon.
- Home: hero spotlight, Continue Watching, Your Library, one row per addon catalog (deterministic addon + catalog order).
- Search across addon catalogs that support search plus local matches.

### Live TV (M3U)

- **Live TV tab** is now real: header with channel/playlist count, search, Add M3U playlist button.
- **Groups & favourites**: All / ★ Favourites chips plus each playlist group (News, Sports, Movies, Documentary, Kids, Music…). Star channels to pin them to Favourites (saved locally).
- **Channel list**: playlist logos with generated-art fallback, channel name, `Group · playlist name`, favourite star, play button. Search filters channels, groups and playlist names.
- **Live playback**: tapping a channel opens the fullscreen player in live mode — HLS streams (`.m3u8`) play through the platform engine (ExoPlayer on Android, AVPlayer on iOS). Shows a red **LIVE** strip with the playlist name instead of the scrubber; no resume, no watch progress saved, and live channels never appear in Continue Watching/History.
- **M3U parser**: `#EXTINF` attributes (`tvg-id`, `tvg-name`, `tvg-logo`, `group-title`), display names containing commas, `#EXTGRP`, `#EXTVLCOPT` (User-Agent / Referer / Origin headers), URL-derived names, CRLF/BOM handling, deduplication, and non-http entries skipped with pending state reset.
- **Empty/loading/error states**: no playlists yet → Add M3U playlist; loading indicator; load errors with Try again; per-playlist error shown in Settings.

### Customization

- **Settings → Customization → Home layout, posters & sections**
  - Turn the **hero spotlight** on/off for a poster-only home.
  - **Poster size**: Small / Medium / Large (also scales poster title text).
  - **Reorder sections** by dragging the handle (Continue Watching, Your Library, each addon catalog row).
  - **Show/hide** any section with a switch.
  - **Reset to defaults**.
  - Layout preferences persist locally and survive restarts; order and hidden sections for catalogs that are temporarily offline are preserved.
  - If every Home section is hidden, Home explains it and offers a Customize home shortcut.
- **Settings → Playback**
  - Auto-play best source (on/off).
  - Fast start: try the top two sources at once (on/off).
  - Preferred quality: Best available / Up to 1080p / Up to 720p. Higher-quality sources above the cap get a large auto-pick penalty but remain selectable manually in Sources.
  - Allow CAM/TS rips (off by default; when off they appear greyed out as unsupported with a clear reason).

### Playback

- Automatic source picking: asks addons in parallel, filters unsupported entries (e.g. torrent-only), ranks by quality/tier/codec/size; viewer preferences applied.
- Fast start: tries the top two playable sources at once, keeps whichever initializes first, disposes the loser, and falls back to the next batch automatically.
- Manual Sources sheet: all results with addon badge, quality/tier/size tags; unsupported entries greyed with reasons.
- Player: landscape fullscreen, scrubber, ±10s, auto-hiding controls while playing; controls stay visible while paused or buffering; pressing Play at the end restarts from 0.
- Resume + Continue Watching (saved every 5s and on pause/exit); Library; History.
- Subtitles from subtitle addons, rendered by the app (SRT/WebVTT, language switch during playback; previous selection reflected in the button tooltip).
- Series: episode list with per-episode progress, Play resumes the latest in-progress episode or the next unfinished one; per-episode manual source picker; episode titles like `Series · S01E02 · Episode`.

### Other

- Legal screens (drafts): Terms of Use, Acceptable Use, Privacy Policy, Copyright & Takedowns; placeholder contact `support@vela.app`.
- About + open-source licenses.

## Deliberately not built (legal / store guardrails)

No bundled addons, catalogs, channels, providers, or playlists. No addon directory or recommendations. No JavaScript plugin execution. No debrid/torrent/usenet engine. No downloading or recording remote streams. No DRM circumvention. No hidden features.

## Cost rule

Everything to build and test is free: Flutter, Android SDK/emulator, Xcode/Simulator, local test addon, locally generated test movies and subtitles, GitHub free public repo/releases. The only planned spending is store publishing later (Google Play $25 one-time, Apple Developer Program $99/year).

## Requirements

Already present on this Mac: Flutter 3.50+, Android SDK + `Medium_Phone_API_37.0` emulator, Java 21, Node.js, ffmpeg, Xcode 27.3 with the iPhone 17 (iOS 27.2) Simulator, and CocoaPods 1.17.

> **Note about Xcode on this Mac:** `xcode-select` currently points at CommandLineTools, not Xcode.app. Either run `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` once, or prefix iOS commands with `PATH="$PWD/tools/devbin:$PATH" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` (the tiny `tools/devbin/xcrun` wrapper makes Xcode's SDK visible to Flutter build hooks without sudo).

## Run it

### 1. Start the local test addon (dev only — never ship)

```bash
node tools/test_addon/server.mjs
```

Serves locally generated test-pattern clips and subtitles on port 8899:

- Android emulator: `http://10.0.2.2:8899/manifest.json`
- iOS Simulator / desktop: `http://127.0.0.1:8899/manifest.json`
- Physical phone on the same Wi-Fi: `http://<your-mac-LAN-ip>:8899/manifest.json`

Test content: 3 films + 1 series (3 episodes) with poster art; for "The Quiet Orbit" an intentionally dead high-ranked 2160p link (tests fast-start fallback), 1080p/720p streams, English/Spanish SRT subtitles, and a torrent-only entry that should appear unsupported.

For **Live TV** testing it also serves a dev M3U playlist and a locally generated HLS stream:

- Android emulator playlist: `http://10.0.2.2:8899/playlist.m3u`
- iOS Simulator / this Mac: `http://127.0.0.1:8899/playlist.m3u`
- Physical phone on same Wi-Fi: `http://<your-mac-LAN-ip>:8899/playlist.m3u`

Add it from onboarding's **M3U playlist** card or from Live TV → Add M3U playlist. The playlist has 6 channels across News / Sports / Movies / Documentary / Kids / Music, all pointing to a 24s HLS test pattern with locally generated poster logos.

### 2. Run the app

```bash
cd ~/Desktop/vela
flutter run                         # pick emulator / simulator / desktop
flutter build apk --debug           # build/app/outputs/flutter-apk/app-debug.apk
```

On first launch: **Create your account** → onboarding → **Add your first source** → paste the test addon URL → tick the rights box → Add source.

> Debug builds allow cleartext HTTP for the local test addon (Android `usesCleartextTraffic`, iOS ATS exception). Tighten before release.

### 3. Tests & analysis

```bash
flutter analyze     # clean
flutter test        # 21 unit tests: manifest parsing, URL normalization, ranking + preference filters, subtitles, M3U parser, account hashing/sign-in, settings round-trip
```

### 4. iOS Simulator build

```bash
cd ~/Desktop/vela
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcrun simctl boot "iPhone 17" 2>/dev/null || true
PATH="$PWD/tools/devbin:$PATH" flutter build ios --simulator --debug
xcrun simctl install booted build/ios/iphonesimulator/Runner.app
xcrun simctl launch booted app.vela.vela
```

### 5. End-to-end integration test

Requires the test addon server running. Two integration tests run:

1. **First-run addon flow** (cleared preferences): Create account (login gate before onboarding) → onboarding → add addon with rights confirmation → Home catalogs → movie detail → Play (auto-pick + fast-start) → player initialized → Subtitles → English SRT loaded.
2. **Live TV flow**: seeded signed-in account → Live TV tab → Add M3U playlist (`/playlist.m3u` on the test server) with rights confirmation → 6 channels load with groups → favourite a channel and verify the Favourites filter → play a channel → HLS stream initializes in the live player (`LIVE` strip present).

```bash
# iOS Simulator
PATH="$PWD/tools/devbin:$PATH" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  flutter test integration_test/app_test.dart -d 2DB0C503-F6B3-4F18-838E-A9F25C4C1BAA

# Android emulator
flutter test integration_test/app_test.dart -d emulator-5554 \
  --dart-define=VELA_TEST_ADDON=http://10.0.2.2:8899
```

Last run: **All tests passed (2/2)** on both (iOS Simulator ~20s, Android emulator ~35s).

> Note: `flutter test integration_test` installs a test-entrypoint APK/Runner. Rebuild/reinstall the normal app (`flutter build apk --debug` + `adb install -r`) before launching it manually.

## Project layout

```
lib/
  main.dart                 entry, theme, gate (auth → onboarding → shell)
  theme.dart                colors + Material theme
  models/models.dart        manifest, media, stream, subtitle, progress, settings, home layout models
  data/storage.dart         local media/library/settings persistence
  data/account_store.dart   local account + PBKDF2 password hashing + session
  core/addon_client.dart    addon HTTP client (manifest/catalog/meta/stream/subtitles)
  core/stream_ranker.dart   quality detection, source ranking, preference filters
  core/subtitles.dart       SRT/WebVTT parser + active-cue lookup
  core/m3u.dart             M3U / M3U8 playlist parser (EXTINF attrs, EXTGRP, EXTVLC headers)
  state/app_state.dart      ChangeNotifier: account, sources, catalogs, library, progress, settings, layout
  screens/                  auth, onboarding, root shell, home, live TV, search, detail, player, library, settings, customize, legal
  widgets/                  shared UI, add-source sheet, add-playlist sheet, source picker sheet
tools/test_addon/           dev-only Node addon server + generated media/posters/subtitles
tools/devbin/xcrun          local Xcode SDK wrapper for iOS builds without sudo xcode-select
integration_test/           first-run end-to-end smoke test (both platforms)
test/                       unit tests (core, account, m3u)
screenshots/                real Android + iOS screenshots (mockups/ = original design mockups)
```

## Known limitations

- **Account is local to one device** and there is one local account per device. No password reset/recovery (delete the account and its data to start over); no cloud sync yet. Local library/progress files are not encrypted at rest; only the password is hashed.
- Sign-in/create account is intentionally before onboarding, so clearing app data returns to account creation.
- Live TV is M3U-link only: no XMLTV EPG guide yet (channel list + groups + favourites + search only), no Xtream accounts, no local M3U file picker, no channel-number zapping, no recording/timeshift, no catch-up. Playlists reload on launch/refresh.
- Live streams play via the platform HLS support (ExoPlayer/AVPlayer). Unsupported formats show the normal player error/retry. Channel favourites are matched by channel id (tvg-id or generated hash of name+URL).
- Local files and media servers (Jellyfin/Emby/WebDAV) are not wired yet.
- iOS uses AVPlayer through `video_player`; no libmpv fallback yet (MKV/HEVC limited on iOS). Embedded subtitle tracks and ASS styling are not rendered.
- Default Flutter app icon/splash; no profiles, PiP, autoplay-next-episode or external player handoff yet.
- Theming/accent colors are not customizable yet (planned).
- Physical iPhone installation not tested yet; the installed Mac provisioning profile targets another app ID, so a profile for `app.vela.vela` (or an App Store Connect API key / Xcode sign-in) is needed for a signed IPA.
- Legal texts and `support@vela.app` are placeholders; review with a qualified attorney before publishing.

## Legal / store guardrails

Do not bundle addons, catalogs, playlists, channels, or credentials; do not add torrent/debrid/JS-plugin integration; do not market the app as a way to get free copyrighted content. See the plan notes for details.
