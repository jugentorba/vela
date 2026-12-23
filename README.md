# Vela (working title)

A neutral, empty-by-default media hub. Vela ships with no content, no addons, no channels, and no credentials. The user adds their own sources — starting with Stremio-compatible addon manifest links — and Vela turns them into one library with fast, automatic playback.

> **Status:** M1 prototype. Verified on the Android emulator and the iOS Simulator on this Mac (including an automated end-to-end playback/subtitle test passing on both). Physical iPhone and desktop builds are next. $0 spent on development.
> Working title and contact details are placeholders; do a trademark check and legal review before publishing.

## What works in M1

- **Onboarding / empty state** — welcome screen with four source cards (Addon link active, M3U / Xtream / Local files marked "Soon") and a required rights confirmation before adding a source.
- **Sources** — add an addon by manifest URL, validate it, enable/disable, remove. No bundled addons, no directory, no suggested sources.
- **Addon engine** — manifest parsing (string and object resources), catalogs (with optional `search` extra), metadata, streams, subtitles. All requests go directly from the device to the user's addon.
- **Home** — hero spotlight, Continue Watching, Your Library, and one horizontal row per addon catalog. Pull-to-refresh, loading/error/empty states.
- **Search** — searches catalogs that declare search support, plus local matches; debounced, 3-column grid.
- **Title detail** — backdrop/poster art, metadata, description, genres, cast, Play, Library toggle, manual "Choose source" button. Series: season/episode list with per-episode progress.
- **Automatic source picking** — asks every enabled addon in parallel, ranks playable sources (resolution, release tier, codec/HDR friendliness, file-size sanity), drops torrent-only entries as unsupported, and starts the best one.
- **Fast start + fallback** — opens the top two sources at the same time, keeps whichever becomes playable first, disposes the loser, and automatically moves to the next batch if both fail. Never runs in the background — only after tapping Play.
- **Manual source sheet** — all results grouped with addon badge, quality/tier/size tags; unsupported entries shown greyed out with the reason.
- **Player** — fullscreen landscape playback, custom controls, ±10s, scrubbing, auto-hiding controls. Saves progress every 5s and on pause/exit; resumes from saved position with a "Resumed from" toast.
- **Subtitles** — fetches subtitle tracks from the user's subtitle addons, renders SRT/WebVTT itself, supports switching languages/off live during playback. (Embedded subtitle tracks and ASS/font styling are not in M1.)
- **Library & history** — watchlist, Continue Watching rows, History with progress %, remove items, clear history.
- **Settings** — source management, Auto-play best source toggle, Fast start toggle, Legal pages, About + open-source licenses.
- **Legal screens** — drafts of Terms of Use, Acceptable Use, Privacy Policy, and Copyright & Takedowns (contact `support@vela.app` is a placeholder).

## Deliberately not built (legal / store guardrails)

No bundled addons, catalogs, channels, providers, or playlists. No addon directory or recommendations. No JavaScript plugin execution. No debrid/torrent/usenet/USENET engine. No downloading or recording remote streams. No DRM circumvention. No hidden features.

## Cost rule

Everything to build and test is free: Flutter, Android SDK/emulator, Xcode/Simulator, local test addon, locally generated test movies and subtitles. The only planned spending is store publishing later (Google Play $25 one-time, Apple Developer Program $99/year).

## Requirements

Already present on this Mac: Flutter 3.50+, Android SDK + `Medium_Phone_API_37.0` emulator, Java 21, Node.js, ffmpeg, Xcode 27.3 with the iPhone 17 (iOS 27.2) Simulator, and CocoaPods 1.17.

> **Note about Xcode on this Mac:** `xcode-select` currently points at CommandLineTools, not Xcode.app. Either run `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` once, or prefix iOS commands with `PATH="$PWD/tools/devbin:$PATH" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` (the tiny `tools/devbin/xcrun` wrapper makes Xcode's SDK visible to Flutter build hooks without sudo).

## Download (GitHub Releases)

M1 builds are attached to GitHub Releases: https://github.com/jugentorba/vela/releases

- **Android:** `Vela-1.0.0-m1-android.apk` — release build (dev-signed with the Flutter debug keystore, for sideloading/testing; not a Play Store upload). Enable "Install unknown apps" on the phone and open the APK.
- **iOS:** `Vela-1.0.0-m1-ios-unsigned.ipa` — **unsigned** release build for sideloading/re-signing with your own signing tool/certificate (for example Sideloadly, AltStore, ESign or a signing service). It will not install on a stock iPhone as-is.
- `SHA256SUMS.txt` — checksums for both files.

The app ships empty by design — after installing, add your own addon manifest URL from the onboarding screen.

## Run it

### 1. Start the local test addon (dev only — never ship)

```bash
node tools/test_addon/server.mjs
```

It serves locally generated test-pattern clips and subtitles on port 8899:

- Android emulator: paste `http://10.0.2.2:8899/manifest.json`
- iOS Simulator / desktop: `http://127.0.0.1:8899/manifest.json`
- Physical phone on the same Wi-Fi: `http://<your-mac-LAN-ip>:8899/manifest.json`

Test content includes:

- 3 test films and 1 test series (3 episodes), each with poster art
- For "The Quiet Orbit": an intentionally dead high-ranked 2160p link to prove fast-start fallback, a 1080p stream, a 720p stream, and a torrent-only entry that should appear as unsupported
- English and Spanish SRT subtitles
- Range-request streaming for seeking

### 2. Run the app

```bash
cd ~/Desktop/vela
flutter run                         # pick the Android emulator / iOS Simulator / macOS
flutter build apk --debug           # build/app/outputs/flutter-apk/app-debug.apk
```

Install on the running emulator:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

> Debug builds allow cleartext HTTP so the local test addon can be reached. Before release, switch to a network security config (HTTPS-only by default with an explicit user-facing warning for LAN/HTTP sources).

### 3. Tests & analysis

```bash
flutter analyze
flutter test
```

### 4. Run on the iOS Simulator

```bash
cd ~/Desktop/vela
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcrun simctl boot "iPhone 17" 2>/dev/null || true

PATH="$PWD/tools/devbin:$PATH" flutter build ios --simulator --debug
xcrun simctl install booted build/ios/iphonesimulator/Runner.app
xcrun simctl launch booted app.vela.vela
xcrun simctl io booted screenshot ios-home.png
```

On the iOS Simulator use the test addon URL `http://127.0.0.1:8899/manifest.json` (not `10.0.2.2`). `ios/Runner/Info.plist` currently allows cleartext HTTP for local dev — tighten before release.

### 5. End-to-end integration test (iOS Simulator)

Requires the test addon server running. Drives the real app: seeded prefs → Home catalogs → title detail → Play (auto-pick + fast-start) → player initialized → Subtitles → English SRT loaded.

```bash
cd ~/Desktop/vela
PATH="$PWD/tools/devbin:$PATH" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  flutter test integration_test/app_test.dart -d 2DB0C503-F6B3-4F18-838E-A9F25C4C1BAA
```

Last run: `All tests passed!` on both the iPhone 17 / iOS 27.2 Simulator (~9s) and the Android emulator (~31s).

Android variant of the same test:

```bash
flutter test integration_test/app_test.dart -d emulator-5554 --dart-define=VELA_TEST_ADDON=http://10.0.2.2:8899
```

## Project layout

```
lib/
  main.dart                 app entry, theme, gate (onboarding vs shell)
  theme.dart                colors + Material theme
  models/models.dart        manifest, media, stream, subtitle, progress models
  data/storage.dart         local-first SharedPreferences persistence
  core/addon_client.dart    addon HTTP client (manifest/catalog/meta/stream/subtitles)
  core/stream_ranker.dart   quality detection + source ranking
  core/subtitles.dart       SRT/WebVTT parser + active-cue lookup
  state/app_state.dart      ChangeNotifier app state (sources, catalogs, library, progress, settings)
  screens/                  onboarding, root shell, home, search, detail, player, library, settings, legal
  widgets/                  shared UI, add-source sheet, source picker sheet
tools/test_addon/           dev-only Node addon server + generated media/posters/subtitles
tools/devbin/xcrun          local Xcode SDK wrapper for iOS builds without sudo xcode-select
integration_test/           end-to-end smoke test (run on iOS Simulator; requires test addon server)
test/core_test.dart         unit tests for manifest parsing, URL normalization, ranking, subtitles
screenshots/                real Android-emulator + iOS-Simulator screenshots of M1 (screenshots/mockups = original design mockups)
```

## Known M1 limitations / next steps

- iOS Simulator is built and verified (onboarding, Home from the test addon, automated playback + subtitle test). Physical iPhone and macOS desktop builds have not been run yet.
- Live TV (M3U playlists, Xtream accounts, EPG) is placeholder UI only.
- Local files and media servers are not wired yet (cards marked "Soon").
- Sync/accounts are not in M1 — everything is local on the device.
- Uses Flutter's `video_player` (Media3/ExoPlayer on Android, AVPlayer on iOS). No libmpv fallback yet, so MKV/HEVC/VOBSUB support on iOS will be limited until the player layer is expanded. The iOS Simulator's AVPlayer handled the MP4 test clips; fast-start on iOS picked the 720p or 1080p candidate depending on which initialized first.
- Embedded subtitle tracks and ASS/SSA styling aren't rendered; external SRT/VTT from subtitle addons works.
- The test addon's media is generated test-pattern video (24fps→12fps, 60s) — not real movies.
- App icon is still the Flutter default; branding, splash, and store screenshots come later.
- Legal texts are drafts; contact `support@vela.app` is a placeholder. Have a qualified attorney review before publishing.
- No profiles, auto-next-episode, PiP, background audio, downloads, or "More like this" yet.

## Legal note

This is a neutral client. Do not bundle addons or playlists with it, do not advertise it as a way to get free copyrighted content, and do not add torrent/debrid/JS-plugin integration. See `~/.opencode/plan/vela-app-plan.md` for the full product plan, legal research notes, and feature backlog.
