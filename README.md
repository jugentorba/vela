# Vela (working title)

[![CI](https://github.com/jugentorba/vela/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/jugentorba/vela/actions/workflows/ci.yml)

A neutral, empty-by-default media hub. Vela ships with no content, no addons, no channels, and no credentials. The user creates an account first, then adds their own sources — starting with Stremio-compatible addon manifest links — and Vela turns them into one library with fast, automatic playback.

> **Status:** M31 (1.30.0). Verified on the Android emulator and the iOS Simulator on this Mac — 149 unit tests plus 33 automated integration tests (28 app flows incl. profiles, PIN recovery/security, biometric unlock, playback polish/audio tracks/external handoff/Android PiP, subtitle appearance, player keyboard controls, English/Spanish language switching, Xtream editing/zapping/VOD & series, live channel numbers + in-player channel guide, local M3U import, local video files, WebDAV & Jellyfin/Emby servers, theme switching, rotation-safe layout + 5 encrypted-sync flows incl. per-item merge across devices and legacy-KDF migration) pass on both. GitHub Actions CI runs analyze, unit tests and the Android release build (iOS build opt-in via manual dispatch). Physical iPhone install is next. $0 spent on development.
> Working title and contact details are placeholders; do a trademark check and legal review before publishing.

## Download (GitHub Releases)

Builds are attached to GitHub Releases: https://github.com/jugentorba/vela/releases

- **Android:** `Vela-1.30.0-m31-android.apk` — release build (dev-signed with the Flutter debug keystore, for sideloading/testing; not a Play Store upload). Enable "Install unknown apps" on the phone and open the APK.
- **iOS:** `Vela-1.30.0-m31-ios-unsigned.ipa` — **unsigned** release build for sideloading/re-signing with your own signing tool/certificate (for example Sideloadly, AltStore, ESign or a signing service). It will not install on a stock iPhone as-is.
- `SHA256SUMS-m31.txt` — checksums for both files.

The app ships empty by design — after installing, create an account, then add your own addon manifest URL, M3U playlist link, or Xtream-compatible account on the onboarding screen.

## What works in M31

### Account first

- **Login gate before onboarding** — first launch opens "Create your account" (name optional, email, password ≥ 8 chars). After creating the account, onboarding asks for a source.
- **Stays signed in** — you do NOT re-enter the password each time you open the app. The session is remembered on the device, so closing and reopening Vela goes straight to Home. The "Welcome back" sign-in screen appears only after you explicitly **Sign out** (Settings → Account) or delete the account.
- **Secure storage for secrets:** the encrypted-sync config (server URL + **derived sync key**), **Xtream accounts** (usernames/passwords) and **M3U playlist configs** (URLs may embed credentials) are stored in **iOS Keychain / Android Keystore-backed secure storage** via `flutter_secure_storage`, and loaded into memory at launch. Existing plaintext SharedPreferences copies (`vela.sync.v1`, `vela.xtream.v1`, `vela.playlists.v1`) are migrated once on first launch after updating and removed from preferences. Non-secret data (addons, library, progress, settings, profiles incl. PIN hashes and the account password hash — hashes only) stays in SharedPreferences. `Turn off`/`clearSyncConfig` and deleting the account remove the secure entries too.
- **Local-first prototype account** — stored on this device only; the password is stored only as a salted PBKDF2-HMAC-SHA256 hash (new accounts and password resets use 50,000 iterations; existing accounts keep verifying with their stored per-account count). There is no server yet; encrypted cloud sync is a later milestone. This is not server authentication.
- **Settings → Account** — profile card, Edit display name, Sign out, Delete account & local data (confirmation dialog; clears account, sources, library, history, progress, settings and onboarding).
- **Forgot your password? Reset with the account email:** the sign-in screen has **Forgot password?** → **Reset account password**: enter the email stored for the account on this device and a new password (8+ chars, twice). A matching email (case-insensitive) replaces the salt + PBKDF2 hash with a new password, signs in, and the old password stops working. A wrong email is rejected (“That email doesn’t match the account on this device.”). **Device-local:** in this prototype no email is actually sent and inbox ownership is not verified (that requires a server/email provider); the account, name, sources, profiles and sync key are kept. The dialog says so explicitly.
- **Home avatar** shows the active profile's initial on an accent-colored gradient circle; tapping it opens **Profiles** (switch, add, rename, delete).

### Profiles

- **Who's watching:** multiple viewer profiles on one account. The default **Main** profile keeps the existing on-device data (legacy storage keys); every additional profile starts empty with default settings.
- **Separate per profile:** library, watch progress / Continue Watching / History, channel favourites, and all settings (Home layout, hero, poster size, playback preferences, autoplay next, accent color).
- **Shared across profiles:** sources — addons, M3U playlists and Xtream accounts (and their EPG).
- **Main is the account owner:** **only Main** can add profiles (**New profile**, name dialog max 24 chars), rename (pencil), delete (trash) or manage profile PINs — and only while Main itself is active and unlocked. Main can never be deleted. Non-Main profiles get a **switch-only Profiles screen** (a notice says so; no New profile button, rename, delete or PIN controls) and can only switch to unlocked profiles or enter a locked profile's PIN.
- **Tap the Home avatar** (or **Settings → Customization → Profiles**) to open the Profiles screen: tap another profile to switch to it immediately (locked ones ask for their PIN first). From Main, deleting a profile asks for confirmation and removes that profile's library, progress, favourites and settings from the device and cloud sync; the Main profile has no delete button.
- **Persistent:** the active profile and each profile's data are stored locally; the last active profile is restored on launch.
- **Profile PIN lock:** tap the lock icon on any profile to set a **4-digit PIN** (entered twice, digits only). The PIN is stored only as a salted PBKDF2-HMAC-SHA256 hash (`pinSalt` / `pinHash` + `pinIterations`; new PINs 50,000 iterations, legacy 10,000 keeps verifying via its stored count) — never plaintext.
  - Locked profiles show **“Locked · PIN required to switch”** and a filled lock icon. Tapping one asks for the PIN first (“Enter PIN”; wrong PIN clears the field and shows “Wrong PIN. Try again.”); the profile switches only after the correct PIN.
  - The **current session stays unlocked** after switching with the correct PIN. A PIN-locked active profile **starts locked on every app launch / relaunch** with a full-screen gate: profile avatar + name, “This profile is locked”, PIN field, **Unlock**, and “Not you? Sign out”. Wrong PIN stays locked; correct PIN reveals the app.
  - **Attempt cooldown:** after **5 wrong PIN attempts** the profile locks for **30 seconds** — the lock gate / switch dialog shows “Too many attempts. Try again in Ns.” with a live countdown, the Unlock button is disabled, and even the correct PIN is refused until the cooldown ends. The attempt/cooldown state is stored locally (`vela.pin.guard.v1`, never synced) so restarting the app does not bypass it. A correct PIN before the limit resets the counter; setting/resetting/removing the PIN from Main clears the cooldown.
  - **Re-lock in background (Settings → Playback → “Re-lock in background”, default ON, per profile & synced):** when the app is paused/hidden (you switch away), a PIN-locked active profile re-locks; returning shows the lock gate. Turn it off for that profile if you prefer a session that stays unlocked until restart. Unchanged: a PIN-locked active profile always starts locked on launch/relaunch.
  - **Only Main can set, reset or remove PINs:** the lock icon is available only in the Main profile (active and unlocked). Main can overwrite an existing PIN **without knowing the old PIN** (e.g. reset a forgotten Kids PIN) or **Remove PIN** (clears the hash/salt) directly. Non-Main profiles never see PIN controls and the app rejects PIN/profile-management calls from them (`canManageProfiles == false`). While Main is locked at launch, nothing can be managed until it is unlocked.
  - **Forgot Main's PIN? Two recovery paths on Main's lock gate:**
    - **“Forgot PIN? Reset with account password”** — confirm the Vela account password used to sign in on this device (checked against the local salted PBKDF2 hash without changing the session), choose a new 4-digit PIN twice → Main's PIN is replaced (fresh salt/hash), the session unlocks, and the old PIN stops working.
    - **“Forgot PIN & password? Recover with account email”** — if the account password is forgotten too: confirm the account email stored on this device, choose a new Vela account password (8+) and a new 4-digit Main PIN (twice) → account password hash **and** Main's PIN are replaced, the session unlocks. Wrong email/invalid PIN are rejected and nothing changes. Device-local: no email is sent in this version.
    - These recovery options appear **only on Main's lock gate** — non-Main lock gates (Kids etc.) have no password/email recovery, so a child can't reset PINs; instead a locked non-Main gate offers **“Forgot this PIN? Go to Main to reset it”**, which moves to the Main gate (still locked if Main has a PIN; if Main has no PIN it opens Main) where the owner resets the forgotten Kids PIN without the old PIN.
  - New profiles start without a PIN; any profile (including Main) can be locked by Main. Setting/resetting/removing a PIN marks the profile data for automatic cloud sync.
- **Synced:** every profile and its data is included in the encrypted cloud snapshot (payload version 2), including optional PIN salt/hash per profile (the PIN itself never leaves the device). The active-profile selection and the unlocked/locked session state are per-device and not synced; applying a snapshot whose active profile is locked shows the lock gate. Legacy version 1 single-profile snapshots still apply to **Main**.

### Sources and browsing

- Onboarding with five active source cards: **Addon link**, **M3U playlist**, **Xtream account**, **WebDAV server** and **Local files**. Every source requires a rights confirmation before adding.
- M3U playlist source: add an M3U/M3U8 link (optional name, optional EPG link) with a rights checkbox; validate and parse channels; enable/disable/remove in Settings. If your only sources are M3U playlists or Xtream accounts, the app opens on Live TV after onboarding.
- **Local video files (M20):** the onboarding **Local files** card is now active, **Settings → Sources → Local files** shows the count, and Home gets a **Local files** section (reorderable/hideable in Customize home) showing your own videos.
  - **Add video files** opens the native system video picker (`file_picker`, `FileType.video`; iOS `NSPhotoLibraryUsageDescription` added). Picked files are streamed chunk-by-chunk into Vela's private app-support `local_media/` folder (max 4 GB per file) and listed in `vela.local.media.v1` on this device only — never uploaded and never cloud-synced.
  - Tapping a local file (Home card or Local files screen) plays it directly with `VideoPlayerController.file`; local playback does **not** write watch progress/history yet. The **Remove** button in Local files asks for confirmation and deletes Vela's copied file only (the original is untouched); deleting the account removes all copies.
- **Local M3U import (M19):** the Add M3U playlist sheet has **Link** and **Local file or text** modes. In local mode, paste M3U text into the box or tap **Choose .m3u / .m3u8 file** (native file picker; `.m3u`, `.m3u8`, `.txt`, max 2 MB; auto-fills the playlist name from the file name). The text must start with `#EXTM3U` and contain at least one channel; an optional EPG link works the same and falls back to `x-tvg-url`/`url-tvg` in the pasted header. Local playlists get a synthetic `local:<id>` key, their text is stored in `vela.playlists.v1` (OS secure storage + encrypted sync snapshot) and parsed directly on refresh/relaunch — Settings enable/disable/remove them like link playlists.
- Xtream-compatible source: server URL, username, password (optional name) with a rights checkbox. The app verifies the account against `player_api.php`, loads live categories and streams, builds HLS live URLs (`/live/<user>/<pass>/<stream_id>.m3u8`), maps categories to Live TV groups, loads EPG from `xmltv.php`, and lists the account in Settings with channel count, enable/disable, and remove.
- Add addon by manifest URL, validate, enable/disable, remove. URL normalization handles links ending in `/manifest.json`. No bundled addons, no directory, no suggested sources.
- Addon engine: manifest parsing (string and object resources), catalogs (with optional `search` extra), metadata, streams, subtitles. Requests go directly from the device to the user's addon.
- Home: hero spotlight, Continue Watching, Your Library, one row per addon catalog (deterministic addon + catalog order).
- Search across addon catalogs that support search plus local matches.

### Live TV (M3U) + EPG guide (XMLTV)

- **Live TV tab**: header with channel/playlist count, **List / TV Guide toggle**, search, Add M3U playlist button.
- **Groups & favourites**: All / ★ Favourites chips plus each playlist group (News, Sports, Movies, Documentary, Kids, Music…). Star channels to pin them to Favourites (saved locally).
- **Channel list with Now & Next**: each channel row shows `Now · <programme>` (accent), `Next · <programme>`, a thin progress bar for the current programme, plus group/playlist, favourite star and play button. Tap the Now block to open programme details.
- **TV Guide timeline**: 24-hour grid with a fixed channel column, horizontally scrollable timeline starting 30 minutes before the current half-hour (so "now" sits near the left and upcoming hours are visible), hour labels, coloured programme blocks, past programmes dimmed, current programme highlighted, and an orange "now" line. Tap any programme block for a detail sheet (title, channel, time range, category, description, **Watch channel**). Guide respects the current group/favourites/search filter and renders up to 200 channels.
- **EPG links**: add an optional **EPG / XMLTV link** when adding a playlist, or leave it empty and the app automatically uses `x-tvg-url` / `url-tvg` from the `#EXTM3U` header. EPG failures never block channels. Multiple playlists' EPG data is merged. Channels match programmes by `tvg-id` → channel id → XMLTV `<display-name>` alias.
- **XMLTV parser** (`xml` package): channels/display-name aliases, programmes with `start`/`stop` timezone offsets converted to UTC, title/description/category, invalid/zero-length programmes skipped, sorted listings, merged guides. `parseXmltvTime` handles `YYYYMMDDHHmm[ss] ±HHMM`.
- **Live playback**: tapping a channel opens the fullscreen player in live mode — HLS (`.m3u8`) via the platform engine (ExoPlayer/AVPlayer). Red **LIVE** strip with playlist name instead of the scrubber; no resume, no watch progress saved, channels never appear in Continue Watching/History.
- **Channel zapping (previous / next):** when more than one live channel is enabled, the live player top bar adds **Previous channel** / **Next channel** buttons that wrap around the enabled-channel list (M3U playlists then Xtream accounts, the same order as Live TV); switching reloads the stream with a short loading state and updates the channel title and LIVE strip.
- **Channel number + Now/Next strip in the live player (M19):** the live strip shows `#<position> · <playlist/account>` and, when XMLTV EPG is available for the current channel, a `Now · <programme>   Next · <next programme>` line from the merged guide (updates when zapping).
- **Channel numbers in the Live TV list (M24):** every channel row shows `#N` — its 1-based position in the same enabled-channel order used by the live player strip and previous/next zapping.
- **In-player channel guide (M24):** the live player top bar adds a **Channel guide** button that opens the live queue in a bottom sheet: number badge, channel name, `Now · …   Next · …` EPG line from the merged guide, current channel highlighted. Type a **channel number** (for example `5`) and press Go to jump straight to `#5`, or type part of a channel name to filter and tap a row to switch. Includes clear-search, no-match state and loading/error resilience.
- **M3U parser**: `#EXTINF` attributes (`tvg-id`, `tvg-name`, `tvg-logo`, `group-title`), display names with commas, `#EXTGRP`, `#EXTVLCOPT` (User-Agent / Referer / Origin), URL-derived names, CRLF/BOM, dedupe, non-http entries skipped with pending reset.
- **Empty/loading/error states**: no playlists → Add M3U playlist; loading indicators; channel load errors with Try again; guide loading/no-data states (with EPG error or hint); per-playlist error in Settings.

### Xtream accounts

- **Onboarding → Xtream account** card is active; the Add Xtream account sheet collects optional name, server URL, username, password (show/hide), and requires the rights confirmation.
- **Verification:** normalizes `host:port` / trailing slash / `player_api.php` server inputs; checks `user_info.auth`/`status`; friendly errors for wrong details, timeouts, unreachable servers and non-Xtream responses. `Connected, but no live channels were found` is shown for empty accounts.
- **Live channels:** fetches `get_live_categories` and `get_live_streams` in parallel; maps `category_id` → category name as the channel group, `stream_icon` as logo, `epg_channel_id` (or `stream_id`) as the EPG channel id, and builds unique local channel ids. Accounts with custom names show that name in channel subtitles; otherwise `username@host`.
- **EPG:** `xmltv.php?username=…&password=…` is merged into the same XMLTV guide as M3U playlists, so Xtream channels get Now/Next, progress bars and TV guide listings automatically.
- **Everywhere:** Xtream channels join the Live TV list, search, groups, favourites, TV guide and the live player (LIVE strip, no resume/history) alongside M3U channels. The header shows counts like `6 channels · 1 playlist · 1 account`.
- **Manage:** Settings → Sources lists Xtream accounts (badge, channel count, `username@host`), with enable/disable, **edit** and remove (confirmation; saved credentials deleted). Live TV's + menu and empty state offer Add M3U playlist / Add Xtream account.
- **Edit in place:** the pencil icon on an Xtream tile opens the same sheet prefilled (**Edit Xtream account**: name, server, username, password; rights already confirmed). **Save changes** re-verifies the details against the provider, reloads live channels and replaces the cached ones while keeping the account's enabled/disabled state; changing server/username updates its key (duplicate check applies), and errors keep the sheet open without altering the saved account.
- Errors while loading (e.g. account disabled or expired) show per-account messages in Settings and the Live TV retry state.

### Live channel guide & channel numbers (M24)

- **Channel numbers:** Live TV list rows show `#N` next to the channel name (`N` = position in the enabled-channel queue across M3U playlists then Xtream accounts, matching `#N · source` in the live player strip and previous/next zapping).
- **Channel guide sheet:** when playing live TV with 2+ channels, the top bar adds a **Channel guide** button (key `player-live-guide`). It opens a bottom sheet listing that queue: accent number badge, channel name, `Now · <programme>   Next · <next programme>` (or `Next · …` / `No guide data` when the merged XMLTV guide has no current programme), and a volume icon highlighting the channel you're watching.
- **Jump by number or name:** the search field (`Type a channel number or name`) accepts a channel number — submitting `5` jumps directly to channel `#5` (submitting filters to a single match also tunes it) — or filters by name; tapping any row switches the live stream to that channel. Out-of-range numbers just filter (with a no-match message); a clear button resets the search. Dismissing the sheet leaves playback untouched.
- **Still direct HLS:** switching reloads the stream with the short loading state and updates the strip/Now-Next; no recording, timeshift or catch-up.

### Xtream VOD movies & series (M23)

- **Open:** tap an Xtream account tile in Settings → Sources to open its **Xtream library** screen (header shows account name + `username@host`, refresh).
- **Movies tab:** loads `get_vod_categories` + `get_vod_streams`; horizontal category chips (**All** + each category) filter the list; tiles show poster, name and `★ rating · Movie`. Tapping streams `GET /movie/<user>/<pass>/<stream_id>.<container_extension>` directly in the player (container sanitized to simple `[a-z0-9]{2,6}`, fallback `mp4`).
- **Series tab:** loads `get_series_categories` + `get_series`; tiles show cover + name + plot/rating. Tapping a series opens an **Episodes** sheet (`get_series_info&series_id=…`): episodes from all seasons are flattened, sorted by season then episode, labelled `S01E02 · Title` (title fallback `Episode N`, rating shown). Tapping an episode plays `GET /series/<user>/<pass>/<episode_id>.<container>`.
- Loading, error with **Try again**, empty-category and missing-episode states; disabled Xtream accounts are refused. Playback is direct (no progress/history/subtitle handling for Xtream library items yet), and credentials stay in the existing OS secure storage / encrypted sync snapshot.

### WebDAV media servers (M21)

- **Add a WebDAV server:** Onboarding → **WebDAV server** card or **Settings → Add WebDAV server** (optional name, server URL `http(s)://…`, username, password with show/hide, rights confirmation). The URL is normalized (trailing slashes stripped); empty fields and invalid URLs are rejected; `PROPFIND` on the share root verifies reachability and auth with friendly errors (wrong credentials, not found, not WebDAV, unreachable); the same URL + username can't be added twice.
- **Credentials:** stored in OS secure storage (`vela.media_servers.v1`, Keychain/Android Keystore — never in preferences) and included inside the encrypted cloud sync snapshot only, so other devices restore the server automatically.
- **Browser:** Settings tile opens a WebDAV browser: `PROPFIND Depth: 1` listings, folders first (display names preferred), only video files shown (`mp4, m4v, mov, mkv, webm, avi, ts, m3u8, flv, wmv, mpg, mpeg, 3gp`), sizes for files, folder navigation with Up/Back, refresh, loading/error/empty states. XML multistatus parsing is unit-tested (self entry skipped, relative hrefs resolved, percent-encoded names, invalid XML rejected).
- **Playback:** tapping a video streams the file URL directly through the existing player with HTTP Basic `Authorization` headers (status/quiet fixes apply; no watch progress/history yet for WebDAV items).
- **Manage:** Settings tile shows name + `username@host`, enable/disable switch (disabled servers refuse to browse), remove with confirmation; removing deletes the saved credentials from secure storage and sync.

### Jellyfin / Emby media servers (M22)

- **Add a Jellyfin or Emby server:** **Settings → Add Jellyfin / Emby server** → choose **Jellyfin** or **Emby**, optional name, normalized server URL (trailing slash / `player_api.php` stripped), username, password, rights confirmation. **Connect server** signs in via `POST /Users/AuthenticateByName` (`MediaBrowser Client="Vela"…` auth header + JSON `Username`/`Pw`), then verifies the library listing; friendly errors for wrong credentials, unreachable/non-Jellyfin servers and duplicates. Credentials go to OS secure storage (`vela.media_servers.v1`) and the encrypted sync snapshot only.
- **Library browser:** tapping the tile signs in again and lists **Movies + Episodes** (`GET /Users/{id}/Items?Recursive=true&IncludeItemTypes=Movie,Episode&Fields=Overview,ProductionYear&api_key=…`): poster art from `/Items/{id}/Images/Primary?maxHeight=450&api_key=…` (fallback icon), movies as `Name` / `Movie · year`, episodes as `Series · S01E02 · Name` / `Episode · year`, loading/error/retry/empty/refresh.
- **Playback:** direct stream `GET /Videos/{id}/stream?static=true&api_key=…` in the existing player (no progress/history written for server items yet). Enable/disable and remove (deletes credentials from secure storage + sync) use the shared media-server tile.

### Localization & keyboard playback controls (M31)

- **Localization framework:** Flutter gen-l10n ARB setup (`l10n.yaml`, `lib/l10n/app_en.arb`, `lib/l10n/app_es.arb` → generated `AppL10n` in `lib/l10n/`). `MaterialApp` wires `velaLocalizationsDelegates` (`AppL10n.delegate` + `material_ui`-compatible `GlobalMaterialLocalizations.delegates`, since the generated list points at legacy `flutter_localizations` classes that `material_ui` doesn’t recognise) and `supportedLocales: [en, es]`.
- **Language setting:** **Settings → Customization → Language** (key `language-row`) opens a sheet with **System default** / **English** / **Español** (keys `language-option-system|en|es`). `AppSettings.language` (`'system'` default, `'en'`, `'es'`; invalid → `system`) is stored per profile, synced with settings and applied immediately via `MaterialApp.locale`; `system` follows the device locale (Spanish devices get Español, everything else English).
- **Spanish first pass covers:** bottom navigation + side rail labels (Inicio · TV en vivo · Biblioteca · Ajustes), the Settings home screen (title, section labels Cuenta/Sincronización/Fuentes/Personalización/Reproducción/Legal/Acerca de and the Customization rows Perfiles / Inicio, pósters y secciones / Color de acento / Tema / Idioma incl. the Language sheet), the **profile lock gate** (blocked title, PIN prompt, wrong-PIN/cooldown messages, Desbloquear, Desbloquear con biometría, recovery links, sign out) and the localised biometric fallback messages. Material widgets supplied by the delegates follow the locale too. **Other feature screens and dialogs remain in English** (documented; more strings can be added to the same ARB files).
- **Player keyboard / DPAD controls:** the player wraps its content in a focused `Focus` handler (hardware keyboards, tablets, TV remotes/desktop):
  - **Space**, **K** or **Media Play/Pause** → play/pause;
  - **← / →** (or media rewind/fast-forward) → seek back / forward 10 seconds (hold repeats);
  - **M** → mute / unmute (snack “Muted” / “Sound on”; mute state carries over when switching sources/episodes);
  - **Esc** (or GoBack) → leave the player (ignored while in PiP).
  - Keys not handled (e.g. arrows inside a focused slider or text field in a sheet) keep their normal behaviour; the More sheet shows a keyboard hint (`more-keyboard-hint`).

### Biometric unlock & Android backup exclusion (M30)

- **Settings → Playback → “Unlock with biometrics”** (new per-profile `AppSettings.biometricUnlock`, **off by default**, synced with settings): when enabled on the active profile and the device has an enrolled biometric, a **“Unlock with biometrics”** button (key `lock-biometric-button`, fingerprint or face icon) appears on that profile’s PIN lock gate.
- **Biometric-only prompt:** `local_auth` 3.0.4 (`BiometricPrompt` on Android, Face ID / Touch ID on iOS) with `biometricOnly: true` — device passcode/pattern fallback is not accepted; the Vela PIN always stays available as the fallback.
- **Lock gate behaviour:** a successful scan unlocks the profile for the session and clears any wrong-PIN cooldown for it; failure, cancellation, lockout or unavailability keep the gate locked and show a specific message (`Biometric unlock failed. Use your PIN instead.`, `Biometric unlock cancelled…`, `Biometrics are locked…`, `Biometrics aren’t available right now…`) while the PIN field remains focused/usable. Lockout from the system biometric prompt does not count against the 5-attempt Vela PIN cooldown.
- **Switching to a locked profile with biometrics:** the Profiles screen’s “Enter PIN” dialog gains a **Use biometrics** button (key `profile-pin-biometric-button`) when the **active profile** allows biometrics and an enrolled biometric exists; a successful scan switches to the locked profile directly. Unlocked profiles still switch with a single tap; failures fall back to the PIN field with the same messages. (Because the setting is per profile, the active profile’s toggle governs gates shown during its session — e.g. Main with biometrics on can unlock Kids, while Kids’ own default-off setting means Kids’ lock gate stays PIN-only.)
- **Capability probing:** on launch and when enabling the setting, the app asks `local_auth` for device support and enrolled biometrics (`isDeviceSupported` + `getAvailableBiometrics`) and picks a label/icon (Face ID / Touch ID / Face unlock / Fingerprint / Biometrics). If nothing is enrolled, the toggle can be switched on but no biometric button is shown until the device has an enrolled biometric.
- **Android setup:** `MainActivity` now extends `FlutterFragmentActivity`; manifest adds `USE_BIOMETRIC`; launch/normal themes use `Theme.AppCompat.DayNight.NoActionBar` with `androidx.appcompat:appcompat:1.7.0` so the biometric prompt works on Android 8 and below. **iOS:** `NSFaceIDUsageDescription` added (“Vela uses Face ID to unlock PIN-protected profiles on this device.”).
- **Android auto-backup exclusion:** `<application>` now sets `android:allowBackup="false"`, `android:fullBackupContent="false"` and `android:dataExtractionRules="@xml/data_extraction_rules"`; the new rules exclude root/files/database/sharedpref/external from both **cloud backup** and **device-to-device transfer**, so account, library, settings, sync key and local media copies never leave the device through Android backup. (iOS app data still follows Apple’s device backups; Keychain secrets remain `unlocked_this_device` and never migrate.)
- **Test seam:** `BiometricAuth.overrideForTesting` (or `AppState(biometricAuthenticator: …)`) lets automated tests inject a fake authenticator; the production `LocalAuthBiometricAuthenticator` is unit-tested against a fake `LocalAuthentication` (support/enrollment labels, biometric-only/persist flags, exception-code mapping).

### Subtitle appearance (M29)

- **Settings → Playback → Subtitle appearance** opens a sheet with a live preview on a dark “video” backdrop and three groups of options:
  - **Text size:** Small (0.8×), Medium (1.0× default), Large (1.25×), Extra large (1.5×) — scales the subtitle font (18 px base → 14.4 / 18 / 22.5 / 27 px) and its pill padding.
  - **Background:** Off, Subtle (0.35), Medium (0.62 default), Strong (0.85) — black pill opacity behind the cue; with Off/Subtle a soft drop shadow keeps text readable.
  - **Text color:** White (default), Yellow (`#FFE082`), Green (`#B9F6CA`).
- **Live preview:** the preview box renders the current combination immediately (font size, text color, background opacity) and the sheet updates as options are tapped.
- **Applied in the player:** the subtitle overlay now uses the resolved style (`lib/core/subtitle_style.dart` → `SubtitleStyle.fromSettings`), with test keys `player-subtitle-text` / `player-subtitle-box`. It applies to every subtitle cue Vela renders itself (addon SRT / WebVTT tracks on movies, episodes and live TV).
- **Saved & synced:** `AppSettings.subtitleSize`, `subtitleBackground`, `subtitleColor` are stored per profile, validated on load (unknown values fall back to medium/medium/white; legacy JSON without the keys keeps the defaults) and included in the encrypted sync snapshot.

### Accessibility pass (M29)

- **WCAG contrast-tuned palettes:** new `lib/core/accessibility.dart` with WCAG 2.x relative luminance and `contrastRatio`. All three themes were tuned so **every text tier (`text`, `textDim`, `muted`, `faint`) reaches ≥ 4.5:1** on `bg`, `surface` and `surface2` — dark/AMOLED `muted` → `#A3A0AA`/`#A6A2AC`, `faint` → `#88848F`; light `muted` → `#55525C`, `faint` → `#6A6672`. In light mode accent labels (`accent2`) and accent text (`accentText`) are darkened (lerp 0.5 / 0.48 toward black) so **every accent preset reaches ≥ 4.5:1** on background and surface in every theme (asserted by unit tests).
- **Screen-reader labels for posters:** `PosterCard` now exposes one descriptive button label via `Semantics(excludeSemantics: true)` built by `posterSemanticsLabel` — e.g. `The Quiet Orbit, Movie, 2024, Rated 8.1` or `Vela Test Show, Series, 2026, 42% watched` (badge included when present) instead of separate image/title fragments.
- **Player play/pause semantics:** the large centre play/pause control is now a labelled button (`Play` / `Pause`, key `player-play-toggle`), alongside existing tooltips on every other player control.
- **Keyboard focus colour:** the Material theme sets a visible `focusColor` (accent at 28%) for keyboard/DPAD focus on buttons and tabs.
- **Already in place:** nav tabs expose button/selected semantics, icon buttons have tooltips, 48 dp tap targets, 90%–150% text scaling. Still open: full TalkBack/VoiceOver walkthrough, keyboard traversal audit and translations.

### Playback extras: audio tracks, external player & Picture-in-Picture (M28)

- **More playback options button:** the player's bottom control row now ends with a **⋯ More** button (`player-more-button`, tooltip “More playback options”) that opens a **Playback options** sheet with: **Audio track** (with the last picked track as subtitle), **Picture-in-Picture** (Android only, shown when supported) and **Play in another app** (enabled for network streams).
- **Audio-track selection:**
  - The sheet lists the audio tracks the platform player reports for the current stream (`VideoPlayerController.isAudioTrackSupportAvailable()` → `getAudioTracks()`), with a loading spinner, empty state (“No selectable audio tracks for this stream.”), unsupported/error state with **Try again**, and a selected check mark on the active track.
  - Labels are made stable across Android (ExoPlayer, ISO 639-2 like `eng`/`spa`) and iOS (AVFoundation, often `en`/`es`) by mapping 60+ language codes to English names (`lib/core/audio_tracks.dart`: `eng`→English, `spa`→Spanish, …), falling back to the platform label, then the code, then `Track N`. A details line shows codec, Mono/Stereo/N channels and bitrate (or sample rate).
  - Tapping a track calls `selectAudioTrack(id)`, closes the sheet with a snack (`Audio track: Spanish`) and remembers the choice as the More-row subtitle. Opening the picker again shows the platform-reported selection. Works for live and on-demand streams when the stream carries multiple audio tracks.
- **External player handoff:**
  - **Play in another app** appears for absolute `http(s)` stream URLs (addons, Xtream, WebDAV/Jellyfin streams, live HLS). Device-local files (`file://`, app-private local imports) are intentionally not handed off and the row explains “Only available for network streams”.
  - Tapping it pauses in-app playback first (so two players don't overlap), then opens the URL with the system handler via `url_launcher` (`LaunchMode.externalApplication`, new dependency `url_launcher ^6.3.3`); if no app can open it, a snack says so. External playback progress isn't tracked by Vela, and the web URL/credentials are passed to whichever app the user picks.
- **Android Picture-in-Picture:**
  - `MainActivity` now bridges a `app.vela.vela/pip` method channel (`isSupported`, `setPlaybackState`, `enter`, `isInPip`, native `pipChanged` callback) and the manifest marks the activity `supportsPictureInPicture="true"`. While a video is playing the player reports the playing state and video aspect ratio (only when they change); pressing **Home** or opening the app switcher then shrinks playback into a floating PiP window automatically. The More sheet's **Picture-in-Picture** row enters PiP immediately (aspect clamped to Android's 0.42–2.39 range; snack if the system refuses).
  - When PiP starts, native notifies Dart and the player removes all Flutter controls/overlays so only the video remains in the small window; leaving PiP brings the controls back. PiP needs Android 8.0+ and a device that supports the feature — otherwise the row is hidden.
  - **iOS:** `video_player` does not expose an `AVPictureInPictureController`, so the PiP row is not shown on iOS (documented limitation).
- **Dev test addon:** new movie **Twin Voices** (`vela-multi`) serving `media/vela-multi-audio.mp4` — an 8-second 640×360 H.264 test pattern with **two AAC audio tracks** (`eng` and `spa`) — and a single multi-audio stream so audio-track selection can be verified on both platforms.

### Sync quality: per-item merge, retries & KDF v2 (M27)

- **Per-item three-way merge (no more whole-snapshot last-write-wins):** the app keeps an encrypted copy of the last synced snapshot as a common ancestor (`vela.sync.base.v1`, AES-256-GCM ciphertext stored in preferences, key only in OS secure storage). When local and cloud copies both changed since that base, `syncNow` pulls + decrypts the cloud copy, merges it with the local snapshot in `lib/core/sync_merge.dart`, applies the merged result locally and uploads it when it differs from the cloud copy — so edits made on two devices between syncs combine instead of one overwriting the other.
  - **Matched by stable keys and merged per field/item:** addons (`url`), playlists (`url`, or a stable name + content-hash key for URL-less local imports), Xtream accounts (`server|username`), media servers (`id`), profiles (`id`, with PIN salt/hash/iterations treated as **one atomic group**), settings (field by field) and per-profile data (library items by `type:id`, watch progress, intro markers, channel favourites as a three-way set).
  - **Deterministic conflicts:** adding/editing/toggling/deleting different items just merges. When both sides changed the same thing differently, a modification beats a deletion; two different modifications are resolved by comparing canonical JSON (larger wins) and counted. The merge is symmetric, so every device converges on the same payload regardless of which one runs it. Settings conflicts show `Merged changes from another device · N conflict(s) resolved`; clean merges show `Merged changes from another device`.
  - **Fast paths kept:** identical content → `Up to date`; local unchanged → fast-forward (`Updated from the cloud`) with no upload; only local changed → `Synced to the cloud`; no cloud copy → first upload.
  - **Upgrade fallback:** the first conflicting sync after upgrading from a pre-M27 build has no stored base yet, so it behaves like before (takes the cloud copy) and establishes a base for all later syncs.
- **Retries with exponential backoff:** `SyncClient` retries transient failures — network/socket errors, timeouts, HTTP 408/429 and 5xx — up to **3 attempts** with exponential backoff (500 ms → 1 s, capped at 8 s) plus up to 25% jitter. Permanent responses (400/401/404/413) are never retried; after the last failed attempt the same friendly messages are shown. `SyncException` now carries the HTTP `statusCode`.
- **Sync KDF v2 + automatic migration:** new derivations use **210,000 PBKDF2-HMAC-SHA256 iterations** (3.5× the legacy 60,000) with a v2 salt (`vela-sync-salt-v2|email`); `SyncConfig.kdfVersion` records it. When sync is enabled with the passphrase and the cloud record still belongs to a pre-M27 build (v2 auth rejected with 401), the app derives the legacy keys, pulls and decrypts with them, re-encrypts with the v2 key, pushes while **rotating the stored auth hash** (PUT body `authToken`, supported by both the Node server and the Cloudflare Worker) and verifies the result. Success message: `Restored your data from the cloud · security upgraded`.
  - **Existing enabled devices:** because only the derived key (not the passphrase) is stored, a device that already had sync on keeps its legacy key until sync is turned off and on again with the passphrase — that re-enables with v2 and migrates (or restores) the cloud copy. Devices left on the old config get a clear hint (`Cloud data uses a newer security format. Turn sync off and on again with your passphrase.`) instead of a generic wrong-passphrase error. Pre-M27 builds cannot read a copy already migrated to v2.
- **Device & account flows unchanged:** wrong passphrases are still rejected before anything is written; `DELETE` on account removal, automatic debounced/periodic sync timers and the encrypted-sync UI all stay the same.

### Cloud sync (end-to-end encrypted)

- **Settings → Sync**: Turn on encrypted sync, then see **Auto-sync on** status, last-synced time, server host (and any error), plus **Sync now** (manual override) and **Turn off** (removes the local sync key; encrypted cloud copy stays for reconnecting later).
- **Setup**: enter the sync server URL + a sync passphrase (≥ 8 characters). Email + passphrase derive a 256-bit AES key with PBKDF2-HMAC-SHA256 — **210,000 iterations** in M27+ (v2 KDF; pre-M27 builds used 60,000, migrated automatically when sync is re-enabled with the passphrase) — and an HMAC-SHA256 auth token. The passphrase and derived key never leave the device.
- **What syncs** (inside one AES-256-GCM encrypted JSON snapshot, payload version 2): addon manifest URLs, M3U playlist configs (incl. EPG links), Xtream accounts, every viewer profile (name plus optional PIN salt/hash), and each profile's library, watch progress, channel favourites and settings/customization, plus onboarding state. Sync config/key, the active-profile choice, profile unlock state, profile PIN plaintext and the local account password hash are never included.
- **Server sees only**: an opaque 64-hex account id (SHA-256 of lowercased email), an auth-token hash (proves knowledge of the passphrase without revealing it), and the ciphertext blob + revision counter. No plaintext fields are uploaded.
- **Device linking**: if the account already has cloud data, enabling sync on a new device (same email + passphrase) **restores that snapshot** and replaces local data; otherwise the current local data becomes the first encrypted backup.
- **Fully automatic sync (no need to press Sync now):**
  - **On every change** to synced data (adding/removing/toggling sources, library, favourites, account/settings/customization) the app debounces ~2 seconds and then pushes an encrypted snapshot automatically. Watch progress uses a slower 15-second debounce so a playing movie doesn't trigger a sync every few seconds.
  - **While the app is open**, a background timer checks/pushes every 45 seconds.
  - **On app launch and whenever the app returns to the foreground**, it syncs immediately.
  - **Sync now** remains as a manual override; **Turn off** stops the automatic runtime.
- **Protocol (per-item three-way merge, M27)**: the last synced snapshot is kept encrypted as the merge base. If only the local side changed, the local snapshot is uploaded; if only the cloud side changed, it is applied (fast-forward); if both changed, the payloads are merged per item (see the M27 section above), applied locally and pushed when different from the cloud copy; no cloud copy → create revision 1. A wrong passphrase / mismatched key is rejected by the server (401) and never overwrites the cloud copy.
- **Deleting the account** best-effort deletes the encrypted cloud copy before erasing local data and sync config.
- **Backends in `server/`**:
  - `server/node/server.mjs` — zero-dependency Node server (JSON file storage) for local/self-hosting; endpoints `GET /health`, `GET/PUT/DELETE /v1/sync/:accountId` with `X-Vela-Auth`, optional `authToken` rotation on PUT, 4 MB body limit.
  - `server/cloudflare/worker.js` + `wrangler.toml` — Cloudflare Workers + KV version (free plan) for permanent public HTTPS deployment; see `server/README.md` (`npx wrangler login`, `npx wrangler kv namespace create VELA_SYNC`, paste id, `npx wrangler deploy`).

### Up next & autoplay next episode

- Series detail passes an ordered episode queue to the player. When an episode ends, the player saves progress and shows an **UP NEXT** card with the next episode's title and **Cancel / Play now** buttons.
- **Autoplay next episode** (Settings → Playback, default **on**, synced): with auto source picking also on, the card counts down from **8 seconds** and then automatically switches to the next episode inside the same player — fetching that episode's streams with the normal auto-pick + fast-start logic, saving the previous episode's progress and resetting subtitles. Manual seek/play or **Cancel** dismisses the card; pressing play at the end does too.
- If autoplay next is off, the card appears without a countdown and **Play next** starts it when tapped. If auto source picking is off, **Play next** opens the Sources picker for the next episode first.
- No card appears after the last episode in the queue or for movies/live TV.
- Series **Play** on the detail page now waits for the episode list to load (briefly disabled) so it always starts the first/resume episode instead of the bare series id.
- Dev test addon now serves a **4-second test clip** for series episodes so autoplay can be tested quickly (films keep the 24-second clips).

### Tablet / landscape layouts (M26)

- **Rotation unlocked:** the app no longer locks to portrait. Phone flows keep working in portrait; landscape and tablets/large windows get layouts that adapt (the player still switches to landscape while open and returns the device to portrait when closed).
- **Responsive app shell:** `VelaNavScaffold` shows the floating **bottom navigation bar on phones** and a **side rail** (logo + labelled Home / Live TV / Library / Settings buttons, selected pill, scrollable on short heights) on windows **≥ 840 logical px** wide. The body stays in the same layout slot when switching modes, so tabs, scroll positions and in-progress state survive rotation (plus explicit `PageStorageKey`s on the Home, Live TV, Library and Settings lists).
- **Centered, width-capped content on wide screens** (`ReadableWidth` / `VelaLayout`): Home shelf capped at 1200 px with larger poster cards (×1.25) on wide windows; Search results grid grows from 3 columns on phones to up to 8 columns on tablets/desktops (capped at 1200 px and centered); Settings and Library are centered at 820 px; Live TV at 1000 px; the Auth form at 480 px and Onboarding at 560 px.
- **Rotation-resilient details:** `MinWindowWidth` keeps every route/sheet laid out at a minimum of 320 px (clipped) during the brief tiny window sizes iOS reports while rotating, instead of squeezing rows into a few pixels; the hero top bar drops the wordmark for just the logo when narrow, hero buttons wrap onto two lines, channel rows hide the play bubble/logo when very narrow, Settings source tiles hide trailing switches/actions when transiently narrow, and `PrimaryButton` / `GhostButton` labels ellipsize instead of overflowing.
- **What still fits phones only:** detail pages, profiles/customize/legal, browsers and bottom sheets remain single-column phone layouts (centered/scaled on tablets) — no multi-pane master/detail yet.

### Accessibility (M26)

- **Text scaling:** system font scaling is respected from **90% up to 150%** (`clampVelaTextScaler` in the app builder) so fixed-height controls stay usable and readable at larger accessibility sizes without breaking layouts.
- **Screen-reader labels & targets:** bottom-navigation and rail tabs are marked as buttons with `selected` state and “… tab” labels; all icon-only controls have tooltips/labels; primary/ghost buttons and icon buttons meet the Android 48 dp tap-target guideline (asserted in `test/responsive_test.dart` via `meetsGuideline(androidTapTargetGuideline)`).
- **Not done yet:** full TalkBack/VoiceOver pass, WCAG contrast audit, keyboard/focus traversal and translations remain future work.

### Continuous integration (M26)

- **Free GitHub Actions CI** at `.github/workflows/ci.yml` runs on pushes to `main`, pull requests and manual dispatch (with concurrency cancellation and read-only token permissions):
  - **Analyze + unit tests** (Ubuntu): `flutter pub get` → `flutter analyze` → `flutter test` with Flutter 3.50.1 / stable on GitHub-hosted runners.
  - **Android release APK** (Ubuntu, Temurin JDK 17): `flutter build apk --release` (dev-signed, same as local builds) and uploads `app-release.apk` as the `vela-android-apk` artifact for 7 days.
  - **iOS unsigned release build** (macOS): `flutter build ios --release --no-codesign` — **opt-in via manual workflow dispatch** (`ios: true`), because GitHub's free hosted macOS runners repeatedly failed to be acquired for public-repo pushes ("job was not acquired by Runner of type hosted"), which made every push run red. Pushes/PRs run the two Ubuntu jobs only; every release's iOS build is verified locally on this Mac. Actions use `checkout@v5`, `setup-java@v5`, `upload-artifact@v5`. **Verified:** the M28 push run passed **Analyze + unit tests** and **Android release APK** with the iOS job skipped — exit status 0.
- **What CI does not do:** the device integration tests (emulator + iOS Simulator) still run locally on this Mac because they need a running device plus the dev addon and sync servers; CI also does not sign or publish releases. Costs nothing on public repositories.

### Themes & branding (M25)

- **Three in-app themes:** **Dark** (deep charcoal surfaces, default), **AMOLED** (true-black `#000000` background with near-black surfaces, for OLED screens) and **Light** (paper `#F5F2ED` background, white cards, ink text `#1A1B22`). Switch in **Settings → Customization → Theme**; the bottom sheet shows preview swatches + descriptions and marks the current theme.
- **What adapts:** `VelaColors` is now a palette-driven system (`VelaThemeMode` in `lib/theme.dart`) used by every screen — backgrounds, surfaces, text tiers, hairlines, card/chip overlays (white tints in dark/AMOLED, ink tints in light), semantic colors (errors, destructive actions, sync-positive, info) and accent labels (slightly darkened in light mode for contrast). `buildVelaTheme()` builds a matching light or dark Material `ColorScheme`, so Material controls (switches, inputs, text selection, dialogs, snackbars) follow the theme too. System status/navigation bar icon brightness flips with the theme.
- **Persistence & sync:** `AppSettings.theme` (`'dark'`/`'amoled'`/`'light'`, unknown values fall back to `dark`) is stored with settings per profile, included in the encrypted sync snapshot and applied at launch, on profile switch and after sync restore.
- **Deliberately still dark:** the fullscreen video player's controls and poster/hero image overlays (play button, title scrims) stay light-on-media for legibility. The native launch splash stays brand-dark in every theme (the OS splash cannot follow the in-app theme before Flutter starts).
- **Custom app icon:** the Vela mark (rounded ember-gradient tile with dark play triangle) on an ink `#0A0B10` background replaces the default Flutter icon on Android (legacy + adaptive icon with `#0A0B10` background, generated by `flutter_launcher_icons`) and iOS (full AppIcon set, no alpha).
- **Custom splash:** matching brand splash — logo mark + “Vela” wordmark on `#0A0B10` — generated by `flutter_native_splash` for Android (legacy launch background and Android 12+ `windowSplashScreenBackground` / animated icon with the mark-only image and dark icon background) and iOS (`LaunchScreen.storyboard` with light/dark `LaunchImage` + `LaunchBackground` assets).
- **Reproducible artwork:** `tools/branding/generate_icons.py` (Pillow) draws the 1024 master icon, adaptive foreground, wordmark splash and mark-only splash into `assets/icon/` and `assets/splash/`. Regenerate platform assets with `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create` (dev dependencies). No content, catalogs or credentials are bundled.
- **Note:** the new icon/splash are the Vela working-title brand; do a trademark check before store publishing. No Android 13 themed/monochrome icon yet.

### Customization

- **Settings → Customization → Accent color**: six color presets — **Ember** (default), **Ocean**, **Violet**, **Emerald**, **Rose**, **Amber**. Picking one immediately recolors the app: buttons, switches, chips, nav bar, progress bars, the TV guide "now" line, accent labels and the avatar gradient. Saved with settings, synced automatically when cloud sync is on, and restored on next launch.
- **Settings → Customization → Theme**: **Dark** (default), **AMOLED** (true black surfaces) or **Light** (ink-on-paper palette). Picking one rebuilds the whole app immediately, updates status/navigation bar icon brightness, and is saved per profile, synced with settings and restored on launch.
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
  - Autoplay next episode (on/off, default on): 8-second Up next countdown and automatic switch for series.
  - Preferred quality: Best available / Up to 1080p / Up to 720p. Higher-quality sources above the cap get a large auto-pick penalty but remain selectable manually in Sources.
  - Allow CAM/TS rips (off by default; when off they appear greyed out as unsupported with a clear reason).

### Playback

- Automatic source picking: asks addons in parallel, filters unsupported entries (e.g. torrent-only), ranks by quality/tier/codec/size; viewer preferences applied.
- Fast start: tries the top two playable sources at once, keeps whichever initializes first, disposes the loser, and falls back to the next batch automatically.
- Manual Sources sheet: all results with addon badge, quality/tier/size tags; unsupported entries greyed with reasons.
- Player: landscape fullscreen, scrubber, ±10s, auto-hiding controls while playing; controls stay visible while paused or buffering; pressing Play at the end restarts from 0.
- **Playback speed:** the player's speed button (top bar) opens a sheet with **0.5×, 0.75×, 1×, 1.25×, 1.5×, 2×**. Applies to video and audio through the platform player (`setPlaybackSpeed`), shows a pill chip with the current speed when it isn't 1×, and carries over to the next episode in the same player session. If the platform rejects a speed, a snack explains it and speed stays unchanged.
- **Sleep timer:** the moon button in the player controls opens **Off / 15 / 30 / 45 / 60 minutes / End of episode**.
  - Timed: shows a “Sleep N:NN” countdown pill; at zero it pauses playback (saving progress) and shows “Sleep timer ended · playback paused”. Selecting Off cancels it.
  - End of episode: when the episode ends the timer is consumed, playback pauses, and **Up next does not auto-start** — the card appears without a countdown with “Sleep timer ended · tap Play next when ready”; tapping **Play next** still moves to the next episode. Resuming playback clears the notice.
- **Next-episode preview:** during the last 60 seconds of an episode that has another episode queued, a bottom-left pill shows **“Next: <next episode title>”** (hidden once the Up next card appears or the episode ends).
- **Skip intro (manual per-series markers):** for series playback the top bar has an **Intro markers** button opening a sheet with the saved range, pending start and current position:
  - **Set intro start here** captures the current position; play to where the intro ends and reopen the sheet → **Set intro end here** saves the range for that series (requires moving past the start, >250 ms). **Clear intro markers** removes it.
  - While playback is inside a saved intro range, a **“Skip Intro”** pill appears bottom-right above the controls; tapping seeks straight to the range end. Rewinding back into the intro shows the button again.
  - **Settings → Playback → Auto-skip intro** (default **off**, per profile & synced): when on, entering a saved intro range jumps past it automatically once per episode.
  - Markers live in `vela.intro.markers.v1` and are included in the encrypted cloud snapshot (restored on other devices). They are per series and shared across profiles; movies and live TV have no intro markers.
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

Add it from onboarding's **M3U playlist** card or from Live TV → Add M3U playlist. The playlist has 6 channels across News / Sports / Movies / Documentary / Kids / Music, all pointing to a 24s HLS test pattern with locally generated poster logos. Its `#EXTM3U` header includes `x-tvg-url="…/epg.xml"`, so Now/Next and the TV guide fill in automatically; the dev server generates 48 programme listings around the current time (8 one-hour slots per channel, so there is always a current and next programme).

For **cloud sync** testing, run the dev sync server in another terminal:

```bash
node server/node/server.mjs          # http://127.0.0.1:8787, emulator: http://10.0.2.2:8787
```

Then in Vela → Settings → Sync, enter that URL and a passphrase. For a permanent public HTTPS endpoint, deploy `server/cloudflare` to your own free Cloudflare account (steps in `server/README.md`). For a temporary public URL without an account, `cloudflared tunnel --url http://127.0.0.1:8787 --protocol http2` prints a `https://*.trycloudflare.com` URL while cloudflared + the Node server stay running.

The dev server also has a **mock Xtream-compatible API** for testing (not a real provider):

- Server URL: `http://<computer-or-emulator-address>:8899` (no path)
- Username: `demo`
- Password: `secret`
- Endpoints: `player_api.php` (account check, `get_live_categories`, `get_live_streams`), `xmltv.php` (EPG), `/live/<user>/<pass>/<stream_id>.m3u8` (rewritten HLS playlist). Wrong credentials return `auth: 0`; wrong live credentials return 403.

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
flutter test        # 149 unit tests: addon manifest parsing, URL normalization, stream ranking + preference filters, subtitles, M3U parser + EPG header, XMLTV parser/timezones/guide lookups, Xtream URL/API/stream builders, sync key derivation + AES-GCM encryption/tamper/wrong-key, sync client (pull/push/delete/401/404), account hashing/sign-in, settings round-trip incl. autoplayNext defaults and accent color validation, profile model/storage isolation + AppState profile add/switch/rename/delete, profile PIN validation/hashing/verification, owner-only profile/PIN management (non-Main rejected), Main reset without old PIN, Main locked state, Main can't be deleted, account-password verification without session change, Main PIN recovery via account password (wrong password/invalid PIN rejected, non-Main recovery refused), account password reset with email (email match required, old password invalid, new password works), Main recovery with account email (resets password + PIN, wrong email/PIN rejected, refused on non-Main lock gate), non-Main lock gate routing to Main gate, legacy 10k vs new 50k PIN iteration compatibility, PIN attempt cooldown (limit, correct PIN refused during cooldown, persisted across relaunch, expiry, success/reset clears), background re-lock on pause (default on, per-profile opt-out, relockOnBackground settings round-trip), secure storage (memory store, legacy plaintext sync/xtream/playlist migration into secure storage + prefs cleanup, writes never return to prefs, reopen persistence, clearSyncConfig/clearUserData cleanup, secure value wins over stale prefs copy), sleep timer runner (per-second countdown, fires once at zero, cancel, replace/restart, zero duration ignored), intro markers (range validation/JSON, autoSkipIntro default off/round-trip, AppState save/persist/clear per series + invalid ignored), local playlists (PlaylistConfig content JSON/isLocal, addLocalPlaylist validation incl. #EXTM3U and EPG URL, channels cached, refresh reparses stored content, secure-storage persistence, reload on fresh AppState), local media files (LocalMediaFile JSON, StreamCandidate localPath copy, LocalMediaStore file/stream copy into local_media + delete + missing source, AppState import/persist/restore/remove, not synced), WebDAV (URL normalization, video extensions, multistatus parsing: displayname/collection/size/self-skip/sort, auth + Depth header + 401/404/500 mapping via mock HTTP, AppState add/verify/duplicate/browse/disable/remove with secure storage persistence), Jellyfin/Emby (URL normalization/kind labels, item parsing for movies + episodes with poster/stream URLs, mock HTTP login/items + 401/502/malformed responses, AppState add/duplicate/Emby kind/browse/disable/remove + secure storage restore), Xtream VOD/series (URL builders with encoded creds + container sanitizing, category parsing map/list/dupes, VOD fields + icon filtering, series cover fallback/plot, episode flattening/sorting/season-episode string-or-number handling/default titles), themes (settings default dark / round-trip amoled + light / invalid + legacy fallback, dark vs AMOLED vs light palettes + Material theme brightness/colors, tint & semantic color + accent-text adaptation in light mode, AppState.setTheme persistence/validation/restore across relaunch), responsive layout (nav rail breakpoint at 840 px + tablet detection + poster column counts for phone/tablet/wide windows, text-scale clamp 90–150%, ReadableWidth max-width cap + centering on wide windows and full width on phones, MinWindowWidth clipping instead of squeezing below 320 px, VelaNavScaffold bottom nav on phones vs side rail on wide windows with tap switching + Android 48 dp tap-target guideline), sync merge (canonical JSON/hash order independence, clean three-way merges of additions/edits/deletes, symmetric results regardless of which side is local, field-level settings merge + deterministic conflict tie-break + conflict count, atomic PIN group never mixing salt/hash, atomic library/progress/intro-marker merges with modification-beats-deletion, three-way favourites set, new/deleted profiles and profile data), sync KDF + client (v2 210k vs legacy 60k iterations produce different keys/auth for the same account namespace, cross-version decryption fails, pull/delete retries on 503/429/5xx and network/timeout errors with 500ms→1s backoff and maxAttempts cap, 401/413 not retried, push retry + auth-token rotation body), sync flow with an in-memory fake backend (per-item merge applied locally + pushed, conflict message, fast-forward without upload, local-only push, legacy cloud copy migrated & auth rotated on enableSync, wrong passphrase leaves cloud/binary untouched, old local config re-enable hint, transient failures retried), playback extras (audio language code mapping en/eng/es/spa/…, label precedence language→platform label→code→Track N, details formatting codec/channels/bitrate/sample-rate, external handoff eligibility http/https only with file/ftp/magnet rejected, Android PiP bridge channel calls isSupported/setPlaybackState/enter/isInPip + native pipChanged updates the notifier, unsupported devices short-circuit, non-Android platforms never touch the channel), subtitle appearance (style defaults, enum id parsing + invalid fallbacks, font/padding/opacity/color/shadow resolution, AppSettings round-trip/invalid/legacy defaults, AppState setter persistence/validation/restore), accessibility (WCAG contrast ratio math, all text tiers ≥ 4.5:1 on bg/surface/surface2 in dark/AMOLED/light, accentText + accent2 ≥ 4.5:1 for every accent preset in all three themes, poster semantics labels with type/year/rating/badge/progress), biometric unlock (availability labels for face/fingerprint/both per platform, local_auth exception-code → outcome mapping, friendly error messages keeping the PIN fallback, LocalAuthBiometricAuthenticator with a fake LocalAuthentication: support/enrollment checks, biometric-only + persist flags, success/false/exceptions, BiometricAuth override, AppSettings.biometricUnlock default false/JSON, AppState toggle persists/validates and requires enrollment, active-gate unlock failure/cancel/cooldown-clearing success, switching to a locked profile with biometrics respecting the active profile's setting, no call when off/unenrolled), localization (English/Spanish ARB key parity, no empty values, matching `{placeholders}`, generated `AppL10n` lookups for shell/Settings/lock strings in en + es, localised biometric fallback messages keeping the PIN hint, `AppSettings.language` default system / round-trip / invalid + legacy fallback, `AppState.setLanguage` persistence/validation/restore)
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

### 5. End-to-end integration tests

Requires the test addon server running. Twenty-eight app-flow integration tests run:

1. **First-run addon flow** (cleared preferences): Create account (login gate before onboarding) → onboarding → add addon with rights confirmation → Home catalogs → movie detail → Play (auto-pick + fast-start) → player initialized → Subtitles → English SRT loaded.
2. **Live TV + EPG flow**: seeded signed-in account → Live TV tab → Add M3U playlist (`/playlist.m3u` on the test server) with rights confirmation → 6 channels load with groups → EPG auto-detected from the playlist header → `Now · …` / `Next · …` appear → favourite a channel and verify the Favourites filter → open the **TV guide** timeline and verify it renders → back to channel list → play a channel → HLS stream initializes in the live player (`LIVE` strip present).
3. **Xtream flow**: signed-in account → Live TV → Add Xtream account (`http://<server>`, username `demo`, password `secret` on the dev test server) with rights confirmation → verification + 6 channels load (`6 channels · 1 account`) → EPG arrives via `xmltv.php` (`Now · …` / `Next · …`) → play a channel → stream initializes via the Xtream `/live/...m3u8` URL (`LIVE` strip present).
4. **Autoplay-next flow**: seeded addon → Search "Vela Test Show" → series detail waits for episodes → Play episode 1 (4s test clip) → **UP NEXT** card appears with S01E02 and a countdown → with no taps, the player switches itself to episode 2 (S01E02 title replaces the card).
5. **Accent color flow**: signed-in account → bottom nav Settings → scroll to Customization → Accent color → pick **Ocean** → the active accent becomes Ocean app-wide, the in-memory setting is `ocean`, and the persisted settings JSON contains `"accent":"ocean"`.
6. **Profiles flow**: signed-in account → set Main accent Ocean (legacy settings key) → tap Home avatar → Profiles → New profile "Kids" → becomes active with defaults (ember) and avatar initial K → set Kids accent Violet, autoplay off and add a library item (written under `vela.*.<profileId>` keys while Main's legacy keys are untouched) → avatar → Profiles → tap **Main** → Main's Ocean accent, default autoplay and empty library are back.
7. **Profile PIN flow**: add "Kids", switch back to Main → avatar → Profiles → lock icon on Kids → Set profile PIN (2468 twice) → salted hash persisted, plaintext not in prefs → tap locked Kids tile → Enter PIN dialog → wrong PIN shows "Wrong PIN. Try again." and stays on Main → correct PIN 2468 switches to Kids and returns Home with K avatar → open Profiles as Kids: switch-only notice shown, no New profile / PIN / rename / delete controls → back → relaunch the app → full-screen lock gate appears ("This profile is locked"; no "Forgot PIN?" / email recovery for Kids, only "Forgot this PIN? Go to Main to reset it") → wrong PIN stays locked → correct PIN unlocks and shows the app again.
8. **Main PIN recovery (account password) flow:** Main sets PIN 1357 → hash persisted, plaintext absent → relaunch shows Main's lock gate with "Forgot PIN? Reset with account password" → dialog → wrong account password shows "Wrong account password." and keeps the app locked → correct account password + new PIN 2468 twice resets Main and unlocks to Home (profile hash changed, no plaintext in prefs) → relaunch again → old PIN 1357 fails, new PIN 2468 unlocks.
9. **Forgot account password flow:** seeded account (password `password123`, signed out) → sign-in screen shows **Forgot password?** → dialog notes no email is sent → wrong email shows the mismatch error → mismatched confirmation shows "Passwords do not match." → correct email + matching new password resets and signs in to onboarding; prefs contain neither plaintext password; old password no longer signs in, new password does.
10. **Forgot PIN & password flow (email):** Main sets PIN 1357 → relaunch lock gate shows **Forgot PIN & password? Recover with account email** → wrong email rejected and nothing changes → correct email + new account password + new PIN 2468 twice resets both, unlocks to Home (account + profile hashes changed, no plaintext in prefs) → relaunch: old PIN fails, new PIN 2468 unlocks; old account password fails, new one signs in.
11. **Security flow (background re-lock + PIN cooldown):** Main PIN 1357 → unlock → simulate app pause: lock gate reappears; unlock again → turn Re-lock in background off: pause no longer locks → turn it back on → pause locks → 5 wrong PIN attempts: first 4 show “Wrong PIN. Try again.”, 5th shows “Too many attempts. Try again in Ns.” with Unlock disabled and the correct PIN refused → relaunch app: cooldown persists (still shown, correct PIN still refused).
12. **Player speed & sleep timer presets flow:** play a movie → default speed 1.0 with no chips → open Playback speed → pick 1.5× → player `playbackSpeed` becomes 1.5 and the “1.5×” chip appears → open Sleep timer → pick 15 minutes → “Sleep 1x:xx” countdown chip appears → reopen Sleep timer → Off → sleep chip gone, speed chip stays.
13. **Sleep timer “End of episode” flow:** play series episode 1 (4s clip) → set sleep timer to End of episode → episode ends → UP NEXT card appears but **no auto countdown** (“Sleep timer ended” notice/hint shown) → wait past the normal 8-second autoplay window: still on the card, nothing auto-switched → tap **Play next** → switches to episode 2 (S01E02).
14. **Skip Intro + next-episode preview flow:** seeded intro marker for the test series (0.4s–2.6s) → play episode 1 → “Next: …S01E02” preview pill appears → “Skip Intro” button appears on entering the range → tap it → player position jumps to ≥2.4s and the button disappears.
15. **Intro marker sheet flow:** pause series episode 1 → Intro markers sheet shows “No saved intro” → Set intro start here → resume ~0.9s → pause → sheet shows “Pending start:” → Set intro end here saves a valid range to prefs → reopen sheet → Clear intro markers removes it.
16. **Xtream edit + live zapping flow:** add Xtream account (`Old name`) → Settings → pencil on the Xtream tile → edit sheet prefilled (`Old name`, server) → rename to `Living Room` → Save changes → account updated in place (same key, 6 channels reloaded, name persisted in secure storage, not prefs) → Live TV → play `Aurora News` → Previous/Next channel buttons present → Next channel switches the player to another channel (title changes, video ready) → Previous channel brings `Aurora News` back.
17. **Local M3U import + live Now/Next flow:** Live TV → Add M3U playlist → Local file or text mode (pick-file button present, URL field hidden) → paste a 2-channel `#EXTM3U` with `x-tvg-url` + rights → Add playlist → `Local News One` / `Local Sports Two` channels load (`2 channels · 1 playlist`), playlist text in secure storage not prefs → EPG Now/Next appears from the header → play `Local News One` → live player shows the `Now · … Next · …` strip and zapping buttons → Next channel switches to `#2 · …` with video ready.
18. **Local video files flow:** download a sample MP4, import through `AppState.importLocalMediaFile` (same storage path the native picker UI uses) → Home switches from the empty shelf to the Local files section (`1 on this device`, `Local Sample.mp4`) → tap the card → player initializes from the copied local file and no watch-progress key is written → Back → Settings → `Local files (1)` → Remove + confirm → Local files screen shows empty, copied file deleted, original temp file untouched, prefs `vela.local.media.v1` = `[]`.
19. **WebDAV media server flow:** Settings → Add WebDAV server → name `Home NAS`, URL `<dev server>/dav`, `demo` / `secret`, rights → Connect server → server saved in secure storage (not prefs) → Settings tile opens browser → `Movies` / `Shows` folders listed, non-video `readme.txt` hidden → open `Movies` → `The Quiet Orbit.mp4` → plays (VideoPlayer initialized, no progress written) → Back/Up/Back → remove tile + confirm → server list empty and secure storage `[]`.
20. **Jellyfin / Emby server flow:** Settings → Add Jellyfin / Emby server (Jellyfin/Emby kind selector present) → name `Home Jellyfin`, URL `<dev server>/jellyfin`, `demo` / `secret`, rights → Connect → saved in secure storage not prefs (kind `jellyfin`, id `jf…`) → tile opens browser listing `The Quiet Orbit` (`Movie · 2024`) and `Vela Test Show · S01E01 · Pilot` → play movie → VideoPlayer initialized, no progress written → back → back → remove + confirm → server list empty and secure storage `[]`.
21. **Xtream VOD & series flow:** seed Xtream account → Settings tile opens library → Movies shows `The Quiet Orbit` + `Ember Coast` with `Films` / `Sci-Fi` chips → `Sci-Fi` chip hides `The Quiet Orbit`, `All` restores → play movie 201 (VideoPlayer initialized, no progress written) → back → switch to Series → `Vela Test Show` → episodes sheet lists `S01E01 · Pilot` + `S01E02 · Second Signal` → play episode 402 (VideoPlayer initialized, no progress written).
22. **Live channel guide & channel numbers flow:** seed Xtream account → Live TV lists channels with `#1`…`#6` and `Now · ` EPG text → play `Aurora News` → open **Channel guide** sheet (`Channel guide`, entries, Now/Next lines from the merged guide) → type channel number `5` + Go → live player switches to `#5 · Home IPTV` (no longer Aurora News) → reopen guide, filter by name `Aurora`, tap `Aurora News` → player back on Aurora News.
23. **Theme switching flow:** signed-in account → Settings → Theme sheet lists Dark / AMOLED / Light → pick **AMOLED**: `VelaColors.mode == amoled`, settings + persisted JSON `"theme":"amoled"`, theme scaffold background `#000000` → pick **Light**: mode `light`, persisted JSON `"theme":"light"`, MaterialApp theme brightness `light`, scaffold background `#F5F2ED` → pick **Dark** again: scaffold background `#0A0B10`.
24. **Subtitle appearance flow:** Settings → scroll to Playback → `Subtitle appearance` → sheet preview uses defaults (18 px, white text, 0.62 black pill) → pick **Extra large**, **Strong** background and **Yellow** text → preview updates to 27 px / `#FFE082` / 0.85 black pill → settings JSON shows `"subtitleSize":"xlarge"`, `"subtitleBackground":"high"`, `"subtitleColor":"yellow"` → close sheet → Home → The Quiet Orbit → Play → Subtitles → English → first cue renders in the player with `player-subtitle-text` at 27 px, yellow, `player-subtitle-box` with 0.85 black background and 18×9 padding.
25. **Biometric unlock flow:** seeded account → Settings → toggle **Unlock with biometrics** on (injected fake authenticator reports an enrolled fingerprint) → `biometricUnlock:true` persisted → Main gets PIN `1357` and is re-locked via the background-pause hook → lock gate shows `Unlock with biometrics` → failed scan keeps the gate and shows `Biometric unlock failed. Use your PIN instead.` → successful scan unlocks (controls return to Settings; auth called for Main) → create `Kids` with PIN `2468`, switch back to Main, Home → avatar → Profiles → Kids tile → PIN dialog shows `Use biometrics` → biometric scan switches to Kids and closes Profiles (auth called for Kids); Kids’ own setting is off so biometrics aren’t offered in Kids’ session.
26. **Player keyboard controls flow:** play The Quiet Orbit → **Space** pauses and resumes playback → **→** seeks forward (>7s) and **←** seeks back (>7s) → **M** mutes (volume 0, "Muted" snack) and unmutes (volume 1.0) → **Esc** closes the player (VideoPlayer gone, detail page's `Play` visible again).
27. **Language switching flow:** default English (`Home`/`Settings` visible) → Settings → Customization → `Language` sheet (System default / English / Español) → pick **Español** → `language:es` persisted, nav shows `Inicio` / `TV en vivo` / `Biblioteca` / `Ajustes`, Settings rows show `Idioma` / `Perfiles` → set a Main PIN and background-pause → lock gate is Spanish (`Este perfil está bloqueado`, `Introduce el PIN de 4 dígitos para ver contenido como Main.`, `Desbloquear`; wrong PIN → `PIN incorrecto. Inténtalo de nuevo.`; correct PIN unlocks) → Settings → `Idioma` → **English** returns to `Language` / `Profiles` / `Settings` with `language:en` → pick **System default** → `language:system` persisted.
28. **Playback extras flow (multi-audio, external handoff, Android PiP):** play `Twin Voices` (two-audio-track test film) → More sheet shows Audio track / Play in another app (enabled subtitle “Hand this stream to an external player”) and Picture-in-Picture only on Android → Audio track sheet lists `English` + `Spanish` with one selected → tap Spanish → snack `Audio track: Spanish`, sheet closes → reopen More: audio row subtitle is `Spanish` → reopen picker: Spanish row now shows the selected check → leave player/detail → inject a `PlayerScreen` with a recording `externalLauncher` → More → Play in another app → launcher receives `…/media/vela-multi-audio.mp4` and in-app playback is paused → (Android) More → Picture-in-Picture → native `isInPip` via the `app.vela.vela/pip` channel returns true and the Flutter controls disappear while the video keeps rendering (iOS asserts no PiP row).

```bash
# iOS Simulator
PATH="$PWD/tools/devbin:$PATH" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  flutter test integration_test/app_test.dart -d 2DB0C503-F6B3-4F18-838E-A9F25C4C1BAA

# Android emulator
flutter test integration_test/app_test.dart -d emulator-5554 \
  --dart-define=VELA_TEST_ADDON=http://10.0.2.2:8899
```

Last run: **All tests passed (28/28)** on both (Android emulator ~323s test time; iOS Simulator ~200s test time, both plus build/startup).

Encrypted sync integration tests (separate file, 5 tests: (1) device A enables sync and auto-pushes a changed setting without pressing Sync now, then adds a second profile "Kids" with violet accent (Kids can't set its own PIN — the call is rejected), switches back to Main and sets the Kids PIN from there; everything is auto-pushed (only the PIN salt/hash is in the payload); (2) device B with fresh prefs + same email/passphrase restores Main's data/settings and both profiles — Kids keeps its own settings and requires the PIN to switch into (missing/wrong PIN rejected, correct PIN accepted); (3) wrong passphrase is rejected; (4) **per-item merge**: device A edits locally offline (1080p + Ocean) while another device adds a "Guest" profile to the cloud copy, then A's `syncNow` merges — A keeps its edits, gains Guest, the merged snapshot is pushed as the next revision and the cloud copy contains both sides; (5) **KDF migration**: the cloud record is replaced with a legacy 60k-KDF copy, a fresh device enables sync with the passphrase, and `enableSync` transparently re-encrypts with the v2 key + rotates the server auth hash (old auth gets 401, new auth gets 200, revision bumps, follow-up sync is `Up to date`)). Start a fresh sync server first:

```bash
rm -f /tmp/vela-sync-test.json
DATA_FILE=/tmp/vela-sync-test.json PORT=8787 node server/node/server.mjs

# iOS Simulator
PATH="$PWD/tools/devbin:$PATH" DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  flutter test integration_test/sync_test.dart -d 2DB0C503-F6B3-4F18-838E-A9F25C4C1BAA

# Android emulator
flutter test integration_test/sync_test.dart -d emulator-5554 \
  --dart-define=VELA_TEST_ADDON=http://10.0.2.2:8899 \
  --dart-define=VELA_SYNC_SERVER=http://10.0.2.2:8787
```

Last run: **All tests passed (5/5)** on both (Android emulator ~48s, iOS Simulator ~32s incl. build/startup). Device A seeds an intro marker and adds a WebDAV server + a Jellyfin server; device B restores all of them, with the sync config/key, PIN salt/hashes and media-server credentials only in OS secure storage (`vela.sync.v1` / `vela.media_servers.v1` absent from SharedPreferences). Restart the dev sync server with a fresh `/tmp/vela-sync-test.json` between platform runs so device A always starts with no cloud copy.

> Note: `flutter test integration_test` installs a test-entrypoint APK/Runner. Rebuild/reinstall the normal app (`flutter build apk --debug` + `adb install -r`) before launching it manually.

## Project layout

```
lib/
  main.dart                 entry, theme, gate (auth → onboarding → shell)
  theme.dart                colors + Material theme
  models/models.dart        manifest, media, stream, subtitle, progress, settings, home layout models
  data/storage.dart         local media/library/settings persistence (profile-scoped keys; default profile uses legacy keys)
  data/secure_store.dart    secure storage abstraction: iOS Keychain/Android Keystore (flutter_secure_storage) + in-memory test store
  data/local_media_store.dart  copies picked local videos into app-private local_media/ storage, delete helper
  data/account_store.dart   local account + PBKDF2 password hashing + session
  core/addon_client.dart    addon HTTP client (manifest/catalog/meta/stream/subtitles)
  core/profile_pin.dart     4-digit profile PIN validation, salted PBKDF2 hash + constant-time verify
  core/sleep_timer.dart     player sleep-timer countdown runner (tick/cancel/elapsed)
  core/stream_ranker.dart   quality detection, source ranking, preference filters
  core/subtitles.dart       SRT/WebVTT parser + active-cue lookup
  core/m3u.dart             M3U / M3U8 playlist parser + x-tvg-url detection
  core/xmltv.dart           XMLTV EPG parser, timezone handling, Now/Next + guide lookups
  core/xtream_client.dart   Xtream API client (account check, live categories/streams, stream + XMLTV URLs)
  core/sync_crypto.dart     PBKDF2 v2 (210k) + legacy (60k) key derivation, HMAC auth token, AES-256-GCM snapshot encryption
  core/sync_client.dart     sync backend HTTP client (pull/push/delete with X-Vela-Auth, retries + exponential backoff, auth-token rotation)
  core/sync_merge.dart      canonical JSON + content hash, symmetric per-item three-way merge for sync payloads
  core/audio_tracks.dart    audio language-code mapping, track labels + details (codec/channels/bitrate)
  core/external_player.dart external app handoff eligibility (http/https only) + url_launcher wrapper
  core/pip.dart             Android Picture-in-Picture bridge (app.vela.vela/pip channel, PiP state notifier)
  core/accessibility.dart   WCAG relative luminance / contrast ratio helpers + poster semantics labels
  core/subtitle_style.dart  subtitle size/background/color enums + resolved SubtitleStyle for preview and player
  core/biometric_auth.dart  local_auth wrapper (biometric-only prompt, availability labels, outcome/error mapping, test override)
l10n.yaml                   gen-l10n config (ARB dir lib/l10n, template app_en.arb, class AppL10n)
  l10n/                     app_en.arb + app_es.arb, generated AppL10n (en/es), l10n.dart (material_ui-compatible delegates + biometric message helper)
  core/webdav_client.dart   WebDAV PROPFIND client (Basic auth, multistatus XML parsing, video filter)
  core/jellyfin_client.dart Jellyfin/Emby sign-in + movies/episodes listing (poster + direct stream URLs)
  theme.dart                palettes + VelaColors (dark / AMOLED / light), accents, Material theme, shared text styles
  state/app_state.dart      ChangeNotifier: account, sources, catalogs, library, progress, settings, layout
  screens/                  auth, onboarding, root shell, home, live TV, search, detail, player, library, local media, webdav/jellyfin browsers, xtream library, settings, customize, profiles, profile lock, legal
  widgets/                  shared UI, nav_chrome (bottom bar / side rail), responsive (breakpoints, ReadableWidth, MinWindowWidth, text-scale clamp), add-source/add-playlist/add-xtream/add-webdav/add-jellyfin/enable-sync/accent/theme/subtitle-style/language sheets, source picker sheet
assets/icon/, assets/splash/  master icon, adaptive foreground, wordmark splash, mark-only splash (generated by tools/branding/generate_icons.py)
tools/branding/             Pillow generator for app icon + splash artwork (dev-only)
.github/workflows/ci.yml    free GitHub Actions CI: analyze + unit tests, Android release APK; opt-in unsigned iOS build via manual dispatch
tools/test_addon/           dev-only Node addon server + generated media/posters/subtitles (incl. Twin Voices multi-audio clip)
android/app/src/main/kotlin/app/vela/vela/MainActivity.kt  FlutterFragmentActivity + Android PiP bridge (auto-PiP on Home, enter/exit callbacks)
android/app/src/main/res/xml/data_extraction_rules.xml  excludes all app data from Android cloud backup + device transfer
tools/devbin/xcrun          local Xcode SDK wrapper for iOS builds without sudo xcode-select
integration_test/           app_test.dart (first-run, M3U/EPG + local M3U import, Xtream edit/zapping/VOD & series, live channel numbers + in-player channel guide, autoplay-next, accent, theme switching, subtitle appearance, biometric unlock (fake authenticator), player keyboard controls, English/Spanish language switching, playback extras (multi-audio picker, external handoff, Android PiP — kept last because it leaves the activity in PiP), profiles, profile PIN, recovery, security lockout/relock, player speed/sleep timer, skip intro/next preview, local video files, WebDAV server, Jellyfin/Emby server; portrait reset helper keeps flows deterministic after the player's landscape switch) + sync_test.dart (E2EE cloud sync incl. profiles + PIN + intro markers + WebDAV/Jellyfin servers; verifies secure storage)
server/                     sync backend: Node dev/self-host server + Cloudflare Worker/KV (both support auth-hash rotation on PUT) + README
test/                       unit tests (core, account, profiles, m3u, xmltv, xtream, sync, sync merge, sync flow, theme, responsive, playback tools, subtitle style, accessibility, biometric, l10n)
screenshots/                real Android + iOS screenshots (mockups/ = original design mockups)
```

## Known limitations

- **Account is local to one device** and there is one local account per device. Password recovery with the account email and Main PIN recovery (account password or email) are **device-local**: no email is sent and inbox ownership is not verified, so anyone with device access who knows the account email can reset the local account password/PIN. Real email verification (one-time code/link) requires a server/email provider and is the planned upgrade. The sync passphrase has no reset/recovery. Local library/progress files are not encrypted at rest (the cloud copy is).
- **Profile PINs** are a casual/parental lock: 4 digits (10k combinations), salted PBKDF2 hash (new PINs 50,000 iterations, legacy 10,000 kept), 5-attempt / 30-second cooldown (persisted locally), re-lock on app launch/restore and — by default — when the app is paused/hidden (`Re-lock in background` can be turned off per profile). PIN guard state is local only (not synced). Sync config/sync key and Xtream/playlist credentials are in OS secure storage; password/PIN hashes stay salted hashes in preferences. Optional biometric unlock (M30) is off by default per profile and only offered when the device has an enrolled biometric; it never falls back to device passcode, the Vela PIN always remains available, and the active profile's toggle governs lock gates shown during its session. Automated tests inject a fake authenticator (the real local_auth path is compiled and probed on device, but real enrollment/prompt flows are not automated). Sync uses the v2 KDF (210k iterations) since M27. Only Main (owner, active + unlocked) can manage profiles/PINs; Main can't be deleted. On a locked non-Main profile gate, “Go to Main” only moves to Main's gate (still PIN-protected if Main has a PIN).
- **Sync merge model (M27):** changes merge per item/field using the last synced snapshot (encrypted base) as ancestor; conflicting edits to the same value resolve deterministically (canonical-JSON winner, or modification over deletion) rather than by per-field timestamps, and the loser is dropped on every device (the conflict count is shown). Without a base (first conflicting sync after upgrading from pre-M27) or if the base is lost, sync falls back to last-write-wins for that pull. Two devices pushing at the exact same moment can require one more sync round for both to converge (the next periodic/foreground sync finishes the merge). **KDF migration:** devices that already had sync on must turn sync off and on again with the passphrase to move to the v2 KDF (one device migrating first makes other old-config devices show a re-enable hint); pre-M27 builds cannot read a migrated copy. Sync is automatic while the app is running (≈2s debounce after changes, ≈15s for watch progress, every 45s periodic check, on launch and on foreground resume) — but there is **no OS background sync while the app is fully closed**; a change made right before the app is killed is pushed on the next launch. Sync payloads are still capped at 3.5 MB. Sync KDF is 60,000 PBKDF2 iterations in this prototype and the derived sync key is stored in OS secure storage (Keychain/Keystore). Server auth is an HMAC token derived from that key (no server-side user database/email verification yet). A production hardening pass should raise sync KDF iterations (with snapshot/key migration) and add per-item merge/conflict handling.
- The Node sync server stores data in a local JSON file (no backups/rate limits; now also handles 3 retries client-side); the Cloudflare Worker needs your own free Cloudflare account + KV namespace to deploy permanently. CI's macOS iOS job is opt-in via manual dispatch (free macOS runner acquisition kept failing on pushes); analyze/tests + Android release APK run on every push.
- Sign-in/create account is intentionally before onboarding, so clearing app data returns to account creation.
- Xtream support covers **live TV** (always requests `.m3u8` live URLs; providers that only allow `.ts` are not supported yet) plus **VOD movies and series episodes** as a flat library (direct `/movie/…` and `/series/…` container URLs, no transcoding/quality choice, no series metadata pages/season folders/search, no catch-up, no progress/history/subtitles for Xtream library playback). Accounts can be edited in place (re-verifies and reloads channels). Usernames/passwords are stored in OS secure storage (Keychain/Keystore) on this device and are sent only to your provider.
- Live TV has no recording/timeshift/catch-up and no reminder notifications; the in-player channel guide (M24) is a searchable queue list with number jump, not a full timeline grid inside the player. Live sources + EPG reload on launch/refresh (no background refresh while the app sits open).
- EPG must be XMLTV (URL or `x-tvg-url`/`url-tvg` in the M3U header); no support for provider-specific EPG APIs yet. The guide shows a 24-hour window from 30 minutes before the current half-hour and renders up to 200 channels from the current filter. Whole XMLTV is held in memory (large guides may use significant RAM).
- Live streams play via the platform HLS support (ExoPlayer/AVPlayer). Unsupported formats show the normal player error/retry. Channel favourites are matched by channel id (tvg-id or generated hash of name+URL).
- **2C sources are complete:** local M3U import (paste text or native .m3u/.m3u8/.txt picker, max 2 MB), **local video files** (native video picker, copied into app-private storage, max 4 GB each, device-only/not synced), **WebDAV media servers** (HTTP Basic auth only, read-only folder browsing), **Jellyfin/Emby servers** (movies + episodes as one flat library list, sign-in each browse, direct static stream URL, no resume/subtitles/transcoding controls, token passed as `api_key` query), **Xtream VOD movies + series episodes** (flat library, direct container URLs, no resume/subtitles) and the **in-player channel guide + channel-number jump** with channel numbers in the Live TV list. Local playlists and media-server credentials live in the encrypted sync snapshot; very large local playlists count against the 3.5 MB cloud blob limit.
- **Localization (M31):** only English and Spanish are supported; the Spanish translation currently covers the app shell, Settings home, lock gate and language sheet — other feature screens, sheets and dialogs remain English until their strings are added to the ARB files. No RTL language support yet. `system` follows the device locale (any Spanish locale → Español, everything else → English).
- **Keyboard controls (M31):** player-only shortcuts (Space/K play-pause, ←/→ seek 10 s, M mute, Esc back); no volume up/down keys, no remapping/customisation, and no global app shortcuts for tabs/search. On phones they need a hardware keyboard or remote.
- **Biometric unlock & backups (M30):** biometrics are device-bound (no biometric data ever reaches Vela; the OS handles the prompt) and can only unlock profiles when the setting is on and an enrolled biometric exists; a device with no enrollment falls back to PIN only. Android cloud backup and device-to-device transfer are fully excluded for Vela; on iOS, app preferences/media still follow Apple device backups (Keychain secrets stay this-device-only).
- **Subtitle appearance (M29):** styling applies to subtitles Vela renders itself (addon SRT/WebVTT tracks) — embedded container subtitle tracks and ASS/SSA styling are still not rendered. Three text colours and four sizes/background levels are presets (no custom colour picker, font family, outline width or subtitle position); subtitle settings are per profile and synced.
- **Playback extras (M28):** audio-track selection depends on what the platform player (ExoPlayer/AVPlayer) reports for the stream, and the picked track isn't persisted across episodes or sources. External handoff covers `http(s)` streams only (local files stay in-app), pauses in-app playback, and external progress isn't tracked. Picture-in-Picture is Android 8+ only (not exposed by `video_player` on iOS), hides the Flutter controls while active, and closes normally with the system PiP window. iOS uses AVPlayer through `video_player`; no libmpv fallback yet (MKV/HEVC limited on iOS). Embedded subtitle tracks and ASS styling are not rendered.
- Custom app icon and brand splash replace the Flutter defaults (working-title branding; trademark check needed before publishing). Profiles, PIN lock, optional biometric unlock (fingerprint/Face ID), Android backup exclusion, accent colors, dark/AMOLED/light themes, subtitle appearance (size/background/color), autoplay-next, playback speed, sleep timer, next-episode preview, manual skip-intro markers, audio-track selection, external player handoff, Android Picture-in-Picture, local M3U import, local video files, WebDAV and Jellyfin/Emby media servers, Xtream VOD/series and the live channel guide exist; **no auto-detected intros, embedded/ASS subtitle rendering or libmpv fallback yet**. Playback speed is limited to the platform player's supported rates (0.5×–2×). Intro markers are manual, shared across profiles, and assume episodes of a series share similar intro timing.
- Themes: Dark (default), AMOLED and Light are available per profile and sync with settings. No “follow system”/scheduled theme yet; light mode is best-effort across all screens (contrast tuned by hand, not audited for WCAG), the video player and media overlays stay dark, the native splash always stays brand-dark, and no Android 13 themed/monochrome launcher icon is configured.
- Layouts & accessibility: the responsive side rail, centered width caps and multi-column grids cover the app shell, Home, Search, Settings, Library, Live TV and Auth/Onboarding; detail pages, profiles, customize, legal, browsers and bottom sheets remain single-column phone layouts on tablets (no multi-pane master/detail). The player forces landscape while open and returns the device to portrait when closed. System text scaling is clamped to 90%–150% (larger sizes are not supported). Text tiers and accent labels now pass automated WCAG AA contrast checks (≥ 4.5:1) in all themes, nav tabs/poster cards/play-pause expose screen-reader labels and controls meet 48 dp targets — but there has still been no full TalkBack/VoiceOver walkthrough, keyboard traversal audit or translation pass. CI covers analyze, unit tests and the Android release build only (iOS build opt-in) — device integration tests still run locally.
- Physical iPhone installation not tested yet; the installed Mac provisioning profile targets another app ID, so a profile for `app.vela.vela` (or an App Store Connect API key / Xcode sign-in) is needed for a signed IPA.
- Legal texts and `support@vela.app` are placeholders; review with a qualified attorney before publishing.

## Legal / store guardrails

Do not bundle addons, catalogs, playlists, channels, or credentials; do not add torrent/debrid/JS-plugin integration; do not market the app as a way to get free copyrighted content. See the plan notes for details.
