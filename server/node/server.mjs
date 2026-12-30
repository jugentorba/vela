#!/usr/bin/env node
// Vela sync backend (dev / self-hosted).
// Stores only opaque, client-encrypted blobs keyed by an account hash.
// Zero dependencies — runs with plain Node.
//
//   node server/node/server.mjs
//   PORT=8787 DATA_FILE=./sync-store.json node server/node/server.mjs
//
// API:
//   GET    /health
//   GET    /v1/sync/:accountId                (header X-Vela-Auth)
//   PUT    /v1/sync/:accountId                (header X-Vela-Auth, body { blob, deviceName?, authToken? })
//   PUT    /v1/sync/:accountId                (header X-Vela-Reset + body.authToken → password-reset upload)
//   DELETE /v1/sync/:accountId                (header X-Vela-Auth)
//   GET    /v1/account/reset/config           → { emailReset, provider, devMode }
//   POST   /v1/account/reset/request          { email }        → 6-digit code (10 min); dev mode returns devCode
//   POST   /v1/account/reset/verify           { email, code }  → { resetToken } (15 min, one-time)
//
// Dev email mode is on by default for this local server: the reset code is
// printed in the log and returned as `devCode` (set VELA_DEV_EMAIL=0 to
// disable). Production email delivery is implemented in the Cloudflare Worker.

import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PORT = Number(process.env.PORT || 8787);
const HOST = process.env.HOST || '0.0.0.0';
const DATA_FILE = process.env.DATA_FILE || path.join(__dirname, '..', 'data', 'sync-store.json');
const DEV_EMAIL = process.env.VELA_DEV_EMAIL !== '0';
const MAX_BODY_BYTES = 4 * 1024 * 1024;
const MAX_BLOB_CHARS = 3_500_000;
const ACCOUNT_ID_RE = /^[a-f0-9]{64}$/;
const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

const RESET_CODE_TTL_MS = 10 * 60 * 1000;
const RESET_TOKEN_TTL_MS = 15 * 60 * 1000;
const RESET_MAX_REQUESTS = 3;
const RESET_RATE_WINDOW_MS = 15 * 60 * 1000;
const RESET_MAX_ATTEMPTS = 5;
// Abuse protection for reset requests (same defaults as the Cloudflare Worker).
const RESET_DAILY_CAP = (() => { const n = parseInt(process.env.RESET_DAILY_CAP || '', 10); return Number.isFinite(n) && n > 0 ? n : 200; })();
const RESET_IP_HOURLY_CAP = (() => { const n = parseInt(process.env.RESET_IP_HOURLY_CAP || '', 10); return Number.isFinite(n) && n > 0 ? n : 12; })();

fs.mkdirSync(path.dirname(DATA_FILE), { recursive: true });

let store = {};
try {
  if (fs.existsSync(DATA_FILE)) {
    store = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8')) || {};
  }
} catch (err) {
  console.error('Could not read data file, starting empty:', err.message);
  store = {};
}

let writeChain = Promise.resolve();
function persist() {
  // Serialize writes and replace the file atomically.
  writeChain = writeChain.then(async () => {
    const tmp = `${DATA_FILE}.${process.pid}.tmp`;
    await fs.promises.writeFile(tmp, JSON.stringify(store), 'utf8');
    await fs.promises.rename(tmp, DATA_FILE);
  });
  return writeChain;
}

function sha256Hex(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function safeEqual(a, b) {
  const ba = Buffer.from(String(a));
  const bb = Buffer.from(String(b));
  if (ba.length !== bb.length) return false;
  return crypto.timingSafeEqual(ba, bb);
}

function accountIdForEmail(email) {
  return sha256Hex(`vela-sync-account-v1|${email.trim().toLowerCase()}`);
}

function resetCodeHash(accountId, code) {
  return sha256Hex(`vela-reset-code-v1|${accountId}|${code}`);
}

function randomCode() {
  let n;
  do {
    n = crypto.randomInt(0, 4294000000);
  } while (n >= 4294000000);
  return String(n % 1000000).padStart(6, '0');
}

function randomToken() {
  return crypto.randomBytes(32).toString('hex');
}

// In-memory only (dev): reset codes, one-time reset tokens and rate limits.
const resetCodes = new Map(); // accountId -> { codeHash, expiresAt, attempts }
const resetTokens = new Map(); // sha256(token) -> { accountId, expiresAt }
const resetRates = new Map(); // accountId -> { count, resetAt }
let resetDay = { day: '', count: 0 };
const resetIpHours = new Map(); // `${ip}:${hourBucket}` -> count

function sendJson(res, status, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(body),
    'Cache-Control': 'no-store',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type, X-Vela-Auth, X-Vela-Reset',
    'Access-Control-Allow-Methods': 'GET, PUT, DELETE, OPTIONS',
  });
  res.end(body);
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on('data', (chunk) => {
      size += chunk.length;
      if (size > MAX_BODY_BYTES) {
        reject(Object.assign(new Error('Body too large'), { statusCode: 413 }));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')));
    req.on('error', reject);
  });
}

function corsPreflight(res) {
  res.writeHead(204, {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type, X-Vela-Auth, X-Vela-Reset',
    'Access-Control-Allow-Methods': 'GET, PUT, DELETE, OPTIONS',
    'Access-Control-Max-Age': '600',
  });
  res.end();
}

async function readJson(req, res) {
  try {
    return JSON.parse(await readBody(req));
  } catch (err) {
    sendJson(res, err.statusCode === 413 ? 413 : 400, { error: err.statusCode === 413 ? 'payload_too_large' : 'bad_json' });
    return null;
  }
}

async function handleReset(req, res, pathname) {
  const now = Date.now();
  if (req.method === 'GET' && pathname === '/v1/account/reset/config') {
    return sendJson(res, 200, { emailReset: DEV_EMAIL, provider: DEV_EMAIL ? 'dev' : null, devMode: DEV_EMAIL });
  }
  if (req.method !== 'POST') return sendJson(res, 405, { error: 'method_not_allowed' });
  const body = await readJson(req, res);
  if (body === null) return;
  const email = typeof body?.email === 'string' ? body.email.trim().toLowerCase() : '';
  if (!EMAIL_RE.test(email) || email.length > 254) return sendJson(res, 400, { error: 'invalid_email' });
  const accountId = accountIdForEmail(email);

  if (pathname === '/v1/account/reset/request') {
    let rate = resetRates.get(accountId);
    if (!rate || rate.resetAt <= now) rate = { count: 0, resetAt: now + RESET_RATE_WINDOW_MS };
    if (rate.count >= RESET_MAX_REQUESTS) {
      return sendJson(res, 429, { error: 'rate_limited', retryAfter: Math.ceil((rate.resetAt - now) / 1000) });
    }
    const dayKey = new Date(now).toISOString().slice(0, 10);
    if (resetDay.day !== dayKey) resetDay = { day: dayKey, count: 0 };
    const dayEnd = Date.UTC(new Date(now).getUTCFullYear(), new Date(now).getUTCMonth(), new Date(now).getUTCDate() + 1);
    if (resetDay.count >= RESET_DAILY_CAP) {
      return sendJson(res, 429, { error: 'rate_limited', retryAfter: Math.max(1, Math.ceil((dayEnd - now) / 1000)) });
    }
    const ip = req.socket.remoteAddress || '';
    const hourBucket = Math.floor(now / 3600000);
    const ipKey = ip ? `${ip}:${hourBucket}` : null;
    const ipCount = ipKey ? (resetIpHours.get(ipKey) || 0) : 0;
    if (ipKey && ipCount >= RESET_IP_HOURLY_CAP) {
      return sendJson(res, 429, { error: 'rate_limited', retryAfter: Math.max(1, Math.ceil(((hourBucket + 1) * 3600000 - now) / 1000)) });
    }
    if (!DEV_EMAIL) return sendJson(res, 503, { error: 'email_not_configured' });
    rate.count += 1;
    resetRates.set(accountId, rate);
    resetDay.count += 1;
    if (ipKey) {
      if (resetIpHours.size > 5000) resetIpHours.clear();
      resetIpHours.set(ipKey, ipCount + 1);
    }
    const code = randomCode();
    resetCodes.set(accountId, { codeHash: resetCodeHash(accountId, code), expiresAt: now + RESET_CODE_TTL_MS, attempts: 0 });
    console.log(`[vela-dev-email] to=${email} reset code=${code} (expires in 10 min)`);
    return sendJson(res, 200, { ok: true, expiresIn: 600, devCode: code, devMode: true });
  }

  if (pathname === '/v1/account/reset/verify') {
    const code = typeof body?.code === 'string' ? body.code.trim() : '';
    if (!/^\d{6}$/.test(code)) return sendJson(res, 400, { error: 'invalid_code' });
    const rec = resetCodes.get(accountId);
    if (!rec || rec.expiresAt <= now) {
      resetCodes.delete(accountId);
      return sendJson(res, 400, { error: 'code_expired' });
    }
    if ((rec.attempts || 0) >= RESET_MAX_ATTEMPTS) {
      resetCodes.delete(accountId);
      return sendJson(res, 429, { error: 'too_many_attempts' });
    }
    if (!safeEqual(rec.codeHash, resetCodeHash(accountId, code))) {
      rec.attempts = (rec.attempts || 0) + 1;
      if (rec.attempts >= RESET_MAX_ATTEMPTS) {
        resetCodes.delete(accountId);
        return sendJson(res, 429, { error: 'too_many_attempts' });
      }
      resetCodes.set(accountId, rec);
      return sendJson(res, 400, { error: 'invalid_code', attemptsLeft: RESET_MAX_ATTEMPTS - rec.attempts });
    }
    resetCodes.delete(accountId);
    const token = randomToken();
    resetTokens.set(sha256Hex(token), { accountId, expiresAt: now + RESET_TOKEN_TTL_MS });
    return sendJson(res, 200, { ok: true, resetToken: token, expiresIn: 900 });
  }

  return sendJson(res, 404, { error: 'not_found' });
}

async function handleResetPut(req, res, accountId, resetToken) {
  const token = resetToken.slice(0, 256);
  const rec = resetTokens.get(sha256Hex(token));
  if (!rec || rec.accountId !== accountId || rec.expiresAt <= Date.now()) {
    return sendJson(res, 401, { error: 'invalid_reset_token' });
  }
  const body = await readJson(req, res);
  if (body === null) return;
  if (!body || typeof body.blob !== 'string' || body.blob.length < 20) {
    return sendJson(res, 400, { error: 'missing_blob' });
  }
  if (body.blob.length > MAX_BLOB_CHARS) return sendJson(res, 413, { error: 'payload_too_large' });
  const newAuth = typeof body.authToken === 'string' && body.authToken.length > 0 && body.authToken.length <= 256 ? body.authToken : null;
  if (!newAuth) return sendJson(res, 400, { error: 'missing_auth_token' });
  const deviceName = typeof body.deviceName === 'string' ? body.deviceName.slice(0, 64) : null;
  resetTokens.delete(sha256Hex(token));
  const existing = store[accountId];
  const now = Date.now();
  const newHash = sha256Hex(newAuth);
  if (existing) {
    existing.revision = (existing.revision || 0) + 1;
    existing.blob = body.blob;
    existing.updatedAt = now;
    existing.authHash = newHash;
    if (deviceName) existing.deviceName = deviceName;
    await persist();
    return sendJson(res, 200, { revision: existing.revision, updatedAt: existing.updatedAt, deviceName: existing.deviceName || null });
  }
  const record = { authHash: newHash, blob: body.blob, revision: 1, createdAt: now, updatedAt: now, deviceName };
  store[accountId] = record;
  await persist();
  return sendJson(res, 201, { revision: 1, updatedAt: now, deviceName: record.deviceName || null });
}

const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') return corsPreflight(res);

  let pathname;
  try {
    pathname = decodeURIComponent(new URL(req.url, `http://${req.headers.host || 'localhost'}`).pathname);
  } catch {
    return sendJson(res, 400, { error: 'bad_request' });
  }

  console.log(`${req.method} ${pathname}`);

  if (pathname.startsWith('/v1/account/reset/')) {
    try {
      return await handleReset(req, res, pathname);
    } catch {
      return sendJson(res, 500, { error: 'server_error' });
    }
  }

  if (req.method === 'GET' && pathname === '/health') {
    return sendJson(res, 200, { ok: true, service: 'vela-sync', version: 1 });
  }

  const m = pathname.match(/^\/v1\/sync\/([a-f0-9]{64})$/);
  if (!m) return sendJson(res, 404, { error: 'not_found' });
  const accountId = m[1];

  if (req.method === 'PUT' && req.headers['x-vela-reset']) {
    return handleResetPut(req, res, accountId, String(req.headers['x-vela-reset']));
  }

  const auth = (req.headers['x-vela-auth'] || '').toString();
  if (!auth || auth.length > 256) return sendJson(res, 401, { error: 'unauthorized' });
  const authHash = sha256Hex(auth);

  if (req.method === 'GET') {
    const record = store[accountId];
    if (!record) return sendJson(res, 404, { error: 'not_found' });
    if (!safeEqual(record.authHash, authHash)) return sendJson(res, 401, { error: 'unauthorized' });
    return sendJson(res, 200, {
      revision: record.revision,
      updatedAt: record.updatedAt,
      deviceName: record.deviceName || null,
      blob: record.blob,
    });
  }

  if (req.method === 'PUT') {
    const body = await readJson(req, res);
    if (body === null) return;
    if (!body || typeof body.blob !== 'string' || body.blob.length < 20) {
      return sendJson(res, 400, { error: 'missing_blob' });
    }
    if (body.blob.length > MAX_BLOB_CHARS) {
      return sendJson(res, 413, { error: 'payload_too_large' });
    }
    const deviceName = typeof body.deviceName === 'string' ? body.deviceName.slice(0, 64) : null;
    // Optional auth rotation (e.g. client migrated its cloud copy to a newer
    // KDF): authenticated with the current token, the stored auth hash is
    // replaced by the hash of the new token.
    const rotatedAuth = typeof body.authToken === 'string' && body.authToken.length > 0 && body.authToken.length <= 256 ? body.authToken : null;
    const existing = store[accountId];
    const now = Date.now();
    if (existing) {
      if (!safeEqual(existing.authHash, authHash)) return sendJson(res, 401, { error: 'unauthorized' });
      existing.revision = (existing.revision || 0) + 1;
      existing.blob = body.blob;
      existing.updatedAt = now;
      if (deviceName) existing.deviceName = deviceName;
      if (rotatedAuth) existing.authHash = sha256Hex(rotatedAuth);
      await persist();
      return sendJson(res, 200, { revision: existing.revision, updatedAt: existing.updatedAt, deviceName: existing.deviceName || null });
    }
    const record = {
      authHash,
      blob: body.blob,
      revision: 1,
      createdAt: now,
      updatedAt: now,
      deviceName,
    };
    store[accountId] = record;
    await persist();
    return sendJson(res, 201, { revision: 1, updatedAt: now, deviceName: record.deviceName || null });
  }

  if (req.method === 'DELETE') {
    const record = store[accountId];
    if (!record) return sendJson(res, 404, { error: 'not_found' });
    if (!safeEqual(record.authHash, authHash)) return sendJson(res, 401, { error: 'unauthorized' });
    delete store[accountId];
    await persist();
    return sendJson(res, 200, { ok: true });
  }

  return sendJson(res, 405, { error: 'method_not_allowed' });
});

server.listen(PORT, HOST, () => {
  console.log('');
  console.log('Vela sync server running (stores only encrypted blobs)');
  console.log(`  Local URL    : http://127.0.0.1:${PORT}`);
  console.log(`  Android emu  : http://10.0.2.2:${PORT}`);
  console.log(`  Data file    : ${DATA_FILE}`);
  console.log(`  Email reset  : ${DEV_EMAIL ? 'dev mode (codes are logged, returned as devCode)' : 'disabled'}`);
  console.log('');
});
