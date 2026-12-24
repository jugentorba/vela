# Vela sync backend

Vela sync stores **only encrypted blobs**. The app derives an AES-256-GCM key from
your Vela account email + your sync passphrase (PBKDF2-HMAC-SHA256, 60,000
iterations in this prototype). The key never leaves the device. The server sees:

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
Put that URL into Vela → Settings → Sync → Turn on encrypted sync.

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
