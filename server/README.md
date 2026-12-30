# Vela sync backend

Vela sync stores **only encrypted blobs**. The app derives an AES-256-GCM key from
your Vela account email + your sync passphrase (PBKDF2-HMAC-SHA256, 210,000
iterations, v2 KDF). The key never leaves the device. The server sees:

- an opaque account id (`sha256("vela-sync-account-v1|" + lowercase(email))`)
- an auth token hash (the token is HMAC-SHA256 of the encryption key over a fixed string)
- the encrypted blob (nonce + ciphertext + MAC) and a revision counter

No sources, credentials, library titles, history, settings or passphrases are
readable by the server.

## Option A — Cloudflare Workers + KV (free tier)

Requires a Cloudflare account (Workers free plan is enough). One-time setup:

```bash
cd server/cloudflare
npx wrangler login
npx wrangler kv namespace create VELA_SYNC
# paste the returned namespace id into wrangler.toml (replace REPLACE_WITH_YOUR_KV_NAMESPACE_ID)
npx wrangler deploy
```

Wrangler prints a URL like `https://vela-sync.<your-subdomain>.workers.dev`.
The app has the deployed URL built in (M37+) and turns sync on automatically after sign-in; `--dart-define=VELA_SYNC_SERVER=https://…` overrides it for tests / self-hosting.

Check it with:

```bash
curl https://vela-sync.<your-subdomain>.workers.dev/health
```

## Option B — Node server (local, self-hosted, or any Node host)

Zero dependencies (built-in Node HTTP server, JSON file storage):

```bash
node server/node/server.mjs
# PORT=8787 DATA_FILE=/path/to/sync-store.json HOST=0.0.0.0 node server/node/server.mjs
```

- Local: `http://127.0.0.1:8787`
- Android emulator: `http://10.0.2.2:8787`
- iOS Simulator: `http://127.0.0.1:8787`
- Phone on same Wi-Fi: `http://<computer-LAN-IP>:8787`

For internet use, put it behind HTTPS (a reverse proxy, a tunnel, or any Node
host) and use that HTTPS URL in the app. Back up the data file if you care
about the cloud copy; losing it only means re-uploading from a device that is
still signed in to sync.

## API

All sync calls send `X-Vela-Auth: <auth token>`.

| Method | Path | Result |
|---|---|---|
| GET | `/health` | `{ok:true, service:"vela-sync", version:1}` |
| GET | `/v1/sync/:accountId` | `200 {blob, revision, updatedAt, deviceName}` · `404 not_found` · `401 unauthorized` |
| PUT | `/v1/sync/:accountId` body `{blob, deviceName?, authToken?}` | `201` first write, `200` updated `{revision, updatedAt, deviceName}` · `401` if auth hash differs · optional `authToken` rotates the stored auth hash after the current token authenticated (used when a client migrates its cloud copy to a newer KDF) |
| DELETE | `/v1/sync/:accountId` | `200 {ok:true}` · `404` · `401` |

### Email-verified password reset (M41)

| Method | Path | Result |
|---|---|---|
| GET | `/v1/account/reset/config` | `200 {emailReset, provider, devMode}` — whether the server can send reset emails |
| POST | `/v1/account/reset/request` body `{email}` | emails a 6-digit code (valid 10 min, max 5 tries, max 3 requests per email / 15 min) · `200 {ok, expiresIn}` (dev mode also `devCode`) · `429 rate_limited` · `503 email_not_configured` · `502 email_send_failed` |
| POST | `/v1/account/reset/verify` body `{email, code}` | `200 {resetToken, expiresIn}` (one-time, 15 min) · `400 invalid_code` / `code_expired` · `429 too_many_attempts` |
| PUT | `/v1/sync/:accountId` with header `X-Vela-Reset: <resetToken>` and body `{blob, authToken, deviceName?}` | replaces the cloud copy and stores the auth hash of the new `authToken` (derived from the new password) · `200/201` · `401 invalid_reset_token` |

- The request endpoint never reveals whether a cloud copy exists for the email — it sends the same response for every valid address.
- Codes are stored only as `sha256("vela-reset-code-v1|<accountId>|<code>")`, reset tokens only as their SHA-256, both with short TTLs (KV `expirationTtl` on Workers, in-memory maps on the Node server).
- **Email delivery (Cloudflare Worker):** set one provider secret plus the sender — `BREVO_API_KEY`, `SENDGRID_API_KEY` or `RESEND_API_KEY` and `MAIL_FROM` (e.g. `"Vela <you@example.com>"`, the sender must be verified with the provider):
  ```bash
  cd server/cloudflare
  npx wrangler secret put BREVO_API_KEY
  npx wrangler secret put MAIL_FROM
  npx wrangler deploy
  curl https://vela-sync.<your-subdomain>.workers.dev/v1/account/reset/config   # → {"emailReset":true,...}
  ```
  Without a provider the endpoint returns `emailReset:false` and the app keeps its device-local reset. With `VELA_DEV_EMAIL=1` (or `DEV_EMAIL_MODE=1`) the Worker skips real email and returns `devCode` — for tests only.
- **Node dev server:** dev email mode is on by default (no real email is sent; the code is printed as `[vela-dev-email] to=… reset code=…` and returned as `devCode`). Set `VELA_DEV_EMAIL=0` to disable it.
- **Crypto caveat:** cloud sync is end-to-end encrypted with the account password, so a reset cannot decrypt the old cloud copy. After the code is verified, the resetting device derives a new key from the new password, re-uploads its current local data as a fresh encrypted snapshot (replacing the old cloud copy and auth hash) and turns sync on. Other devices must sync with the new password (or sign in again) to fetch the new copy; the old copy is gone.

Abuse limits on `POST /v1/account/reset/request` (M55): besides the per-email limit (3 / 15 min), there is a **global daily cap** (UTC day, default 200 emails — below Brevo's free ~300/day) and a **per-IP hourly cap** (default 12 requests). Both return `429 {error:"rate_limited", retryAfter}` and can be overridden with the `RESET_DAILY_CAP` / `RESET_IP_HOURLY_CAP` environment variables (the per-IP cap uses Cloudflare's `CF-Connecting-IP` header; the Node dev server uses the socket address and in-memory counters). The provider API key stays a Cloudflare secret and is never exposed to the app.

Limits: body ≤ 4 MB, encrypted blob ≤ 3.5 MB. Clients on M27+ derive keys with PBKDF2 210k iterations (v2 KDF) and transparently migrate cloud copies created with the legacy 60k KDF by re-encrypting with the new key and rotating the auth hash.

## Sync protocol (last-write-wins for this milestone)

1. Remote revision unchanged since our last sync → if local snapshot differs from the
   last synced hash, upload a new encrypted snapshot (revision + 1); otherwise "Up to date".
2. Remote revision newer than ours → download, decrypt and apply the cloud snapshot
   (replaces local sources, profiles and each profile's library/progress/settings/
   favourites on this device).
3. No cloud copy → upload the local snapshot to create revision 1.

The encrypted payload is JSON `{version: 2, data: {...}}`: shared sources (addons,
M3U playlists, Xtream accounts, onboarding), the list of viewer profiles
(`profiles`: id/name/createdAt plus optional `pinSalt`/`pinHash` when a profile
has a 4-digit PIN; the PIN itself is never stored or sent) and `profilesData`
keyed by profile id — each with
its own `library`, `progress`, `settings` and `channelFavorites`. The active
profile selection stays local to each device and is not synced. Legacy version 1
single-profile snapshots are still accepted and applied to the default "Main"
profile.

The client syncs **automatically**: about 2 seconds after any change to synced data
(15 seconds for watch-progress ticks), on app launch, when the app returns to the
foreground, and every 45 seconds while the app is open. **Sync now** is only a manual
override. There is no OS-level background sync while the app is fully closed; if the
app is killed before a debounced push fires, the next launch pushes it. Two devices
changing data at the same time resolve by last-write-wins (the later upload wins);
there is no per-item merge yet.

The local copy of the derived key is stored in the app's preferences on the
device (not yet OS Keychain/Keystore). Turning sync off removes the key from
this device while keeping the encrypted cloud copy.
