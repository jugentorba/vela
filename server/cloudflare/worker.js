// Vela sync backend for Cloudflare Workers + KV.
// Stores only opaque client-encrypted blobs. See server/README.md for deploy steps.
//
// Extra endpoints for email-verified password reset (M41):
//   GET  /v1/account/reset/config   → { emailReset, provider, devMode }
//   POST /v1/account/reset/request  { email }                 → emails a 6-digit code (10 min)
//   POST /v1/account/reset/verify   { email, code }           → { resetToken } (15 min, one-time)
//   PUT  /v1/sync/:accountId  with header `X-Vela-Reset: <resetToken>` + body.authToken
//        → replaces the cloud copy + auth hash under the new key derived from the new password.
//
// Email delivery uses the first configured provider (Cloudflare secrets):
//   BREVO_API_KEY, SENDGRID_API_KEY or RESEND_API_KEY, plus MAIL_FROM ("Vela <you@example.com>").
// Without a provider, `VELA_DEV_EMAIL=1` turns on dev mode (the code is logged and returned as `devCode`).

const MAX_BODY_BYTES = 4 * 1024 * 1024;
const MAX_BLOB_CHARS = 3_500_000;
const ACCOUNT_ID_RE = /^[a-f0-9]{64}$/;
const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

const RESET_CODE_TTL_SEC = 600; // 10 minutes
const RESET_TOKEN_TTL_SEC = 900; // 15 minutes
const RESET_MAX_REQUESTS = 3; // per email per window
const RESET_RATE_WINDOW_SEC = 900; // 15 minutes
const RESET_MAX_ATTEMPTS = 5;
// Abuse protection for the reset-request endpoint (beyond the per-email limit):
// a global daily cap keeps spam from burning the email provider's daily quota,
// and a per-IP hourly cap slows down someone requesting codes for many emails.
// Override with the RESET_DAILY_CAP / RESET_IP_HOURLY_CAP environment variables.
const RESET_DAILY_CAP_DEFAULT = 200;
const RESET_IP_HOURLY_CAP_DEFAULT = 12;

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Content-Type, X-Vela-Auth, X-Vela-Reset',
  'Access-Control-Allow-Methods': 'GET, PUT, DELETE, OPTIONS',
};

function json(status, payload) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
      ...CORS,
    },
  });
}

function toHex(buffer) {
  return [...new Uint8Array(buffer)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

async function sha256Hex(value) {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
  return toHex(digest);
}

function safeEqual(a, b) {
  const sa = String(a);
  const sb = String(b);
  if (sa.length !== sb.length) return false;
  let diff = 0;
  for (let i = 0; i < sa.length; i++) diff |= sa.charCodeAt(i) ^ sb.charCodeAt(i);
  return diff === 0;
}

function accountIdForEmail(email) {
  return sha256Hex(`vela-sync-account-v1|${email.trim().toLowerCase()}`);
}

function resetCodeHash(accountId, code) {
  return sha256Hex(`vela-reset-code-v1|${accountId}|${code}`);
}

function randomCode() {
  const buf = new Uint32Array(1);
  let n;
  do {
    crypto.getRandomValues(buf);
    n = buf[0];
  } while (n >= 4294000000); // largest multiple of 1,000,000 below 2^32
  return String(n % 1_000_000).padStart(6, '0');
}

function randomToken() {
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  return [...bytes].map((b) => b.toString(16).padStart(2, '0')).join('');
}

function parseFrom(value) {
  const raw = String(value || '').trim();
  const m = raw.match(/^(.*?)\s*<([^>]+)>$/);
  if (m) return { name: m[1].trim() || 'Vela', email: m[2].trim() };
  return { name: 'Vela', email: raw };
}

function emailProvider(env) {
  if (env.BREVO_API_KEY) return 'brevo';
  if (env.SENDGRID_API_KEY) return 'sendgrid';
  if (env.RESEND_API_KEY) return 'resend';
  return null;
}

function devEmailMode(env) {
  return env.VELA_DEV_EMAIL === '1' || env.DEV_EMAIL_MODE === '1';
}

function resetEmailText(code) {
  return (
    `Your Vela password reset code is ${code}.\n\n` +
    'It expires in 10 minutes and can only be used once.\n' +
    'If you did not ask to reset your Vela password, you can ignore this email — your password stays the same.\n'
  );
}

async function sendResetEmail(env, provider, to, code) {
  const from = parseFrom(env.MAIL_FROM || 'Vela <onboarding@resend.dev>');
  const subject = 'Your Vela password reset code';
  const text = resetEmailText(code);
  try {
    if (provider === 'brevo') {
      const res = await fetch('https://api.brevo.com/v3/smtp/email', {
        method: 'POST',
        headers: { 'api-key': env.BREVO_API_KEY, 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify({ sender: { name: from.name, email: from.email }, to: [{ email: to }], subject, textContent: text }),
      });
      return res.ok;
    }
    if (provider === 'sendgrid') {
      const res = await fetch('https://api.sendgrid.com/v3/mail/send', {
        method: 'POST',
        headers: { Authorization: `Bearer ${env.SENDGRID_API_KEY}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({
          personalizations: [{ to: [{ email: to }] }],
          from: { email: from.email, name: from.name },
          subject,
          content: [{ type: 'text/plain', value: text }],
        }),
      });
      return res.ok;
    }
    if (provider === 'resend') {
      const res = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: { Authorization: `Bearer ${env.RESEND_API_KEY}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ from: env.MAIL_FROM || 'Vela <onboarding@resend.dev>', to: [to], subject, text }),
      });
      return res.ok;
    }
  } catch {
    return false;
  }
  return false;
}

async function handleReset(request, env, url) {
  const pathname = url.pathname;
  if (request.method === 'GET' && pathname === '/v1/account/reset/config') {
    const provider = emailProvider(env);
    const devMode = devEmailMode(env);
    return json(200, { emailReset: !!provider || devMode, provider: provider || (devMode ? 'dev' : null), devMode });
  }
  if (request.method !== 'POST') return json(405, { error: 'method_not_allowed' });
  let body;
  try {
    body = await request.json();
  } catch {
    return json(400, { error: 'bad_json' });
  }
  const email = typeof body?.email === 'string' ? body.email.trim().toLowerCase() : '';
  if (!EMAIL_RE.test(email) || email.length > 254) return json(400, { error: 'invalid_email' });
  const accountId = await accountIdForEmail(email);
  const now = Date.now();

  if (pathname === '/v1/account/reset/request') {
    const rateKey = `resetrate:${accountId}`;
    const rate = await env.VELA_SYNC.get(rateKey, 'json');
    let count = 0;
    let resetAt = now + RESET_RATE_WINDOW_SEC * 1000;
    if (rate && rate.resetAt > now) {
      count = rate.count || 0;
      resetAt = rate.resetAt;
    }
    if (count >= RESET_MAX_REQUESTS) {
      return json(429, { error: 'rate_limited', retryAfter: Math.ceil((resetAt - now) / 1000) });
    }
    // Global daily cap (UTC day) and per-IP hourly cap.
    const envDaily = parseInt(env.RESET_DAILY_CAP, 10);
    const dailyCap = Number.isFinite(envDaily) && envDaily > 0 ? envDaily : RESET_DAILY_CAP_DEFAULT;
    const envIpHourly = parseInt(env.RESET_IP_HOURLY_CAP, 10);
    const ipHourlyCap = Number.isFinite(envIpHourly) && envIpHourly > 0 ? envIpHourly : RESET_IP_HOURLY_CAP_DEFAULT;
    const dayBucket = new Date(now).toISOString().slice(0, 10);
    const dayKey = `resetday:${dayBucket}`;
    const dayEnd = Date.UTC(new Date(now).getUTCFullYear(), new Date(now).getUTCMonth(), new Date(now).getUTCDate() + 1);
    const dayCount = (await env.VELA_SYNC.get(dayKey, 'json'))?.count || 0;
    if (dayCount >= dailyCap) {
      return json(429, { error: 'rate_limited', retryAfter: Math.max(1, Math.ceil((dayEnd - now) / 1000)) });
    }
    const ip = request.headers.get('CF-Connecting-IP') || '';
    const hourBucket = Math.floor(now / 3600000);
    const ipKey = ip ? `resetip:${ip}:${hourBucket}` : null;
    const ipCount = ipKey ? ((await env.VELA_SYNC.get(ipKey, 'json'))?.count || 0) : 0;
    if (ipKey && ipCount >= ipHourlyCap) {
      return json(429, { error: 'rate_limited', retryAfter: Math.max(1, Math.ceil(((hourBucket + 1) * 3600000 - now) / 1000)) });
    }
    const provider = emailProvider(env);
    let dev = false;
    if (!provider) {
      if (!devEmailMode(env)) return json(503, { error: 'email_not_configured' });
      dev = true;
    }
    await env.VELA_SYNC.put(rateKey, JSON.stringify({ count: count + 1, resetAt }), {
      expirationTtl: Math.max(60, Math.ceil((resetAt - now) / 1000)),
    });
    await env.VELA_SYNC.put(dayKey, JSON.stringify({ count: dayCount + 1 }), {
      expirationTtl: Math.max(60, Math.ceil((dayEnd - now) / 1000) + 3600),
    });
    if (ipKey) {
      await env.VELA_SYNC.put(ipKey, JSON.stringify({ count: ipCount + 1 }), { expirationTtl: 3700 });
    }
    const code = randomCode();
    const codeKey = `reset:${accountId}`;
    await env.VELA_SYNC.put(
      codeKey,
      JSON.stringify({ codeHash: await resetCodeHash(accountId, code), expiresAt: now + RESET_CODE_TTL_SEC * 1000, attempts: 0 }),
      { expirationTtl: RESET_CODE_TTL_SEC },
    );
    if (provider) {
      const sent = await sendResetEmail(env, provider, email, code);
      if (!sent) {
        await env.VELA_SYNC.delete(codeKey);
        return json(502, { error: 'email_send_failed' });
      }
      return json(200, { ok: true, expiresIn: RESET_CODE_TTL_SEC });
    }
    console.log(`[vela-dev-email] to=${email} reset code=${code}`);
    return json(200, { ok: true, expiresIn: RESET_CODE_TTL_SEC, devCode: code, devMode: true });
  }

  if (pathname === '/v1/account/reset/verify') {
    const code = typeof body?.code === 'string' ? body.code.trim() : '';
    if (!/^\d{6}$/.test(code)) return json(400, { error: 'invalid_code' });
    const codeKey = `reset:${accountId}`;
    const rec = await env.VELA_SYNC.get(codeKey, 'json');
    if (!rec || !(rec.expiresAt > now)) {
      if (rec) await env.VELA_SYNC.delete(codeKey);
      return json(400, { error: 'code_expired' });
    }
    if ((rec.attempts || 0) >= RESET_MAX_ATTEMPTS) {
      await env.VELA_SYNC.delete(codeKey);
      return json(429, { error: 'too_many_attempts' });
    }
    if (!safeEqual(rec.codeHash, await resetCodeHash(accountId, code))) {
      rec.attempts = (rec.attempts || 0) + 1;
      if (rec.attempts >= RESET_MAX_ATTEMPTS) {
        await env.VELA_SYNC.delete(codeKey);
        return json(429, { error: 'too_many_attempts' });
      }
      const remaining = Math.max(60, Math.ceil((rec.expiresAt - now) / 1000));
      await env.VELA_SYNC.put(codeKey, JSON.stringify(rec), { expirationTtl: remaining });
      return json(400, { error: 'invalid_code', attemptsLeft: RESET_MAX_ATTEMPTS - rec.attempts });
    }
    await env.VELA_SYNC.delete(codeKey);
    const token = randomToken();
    await env.VELA_SYNC.put(
      `resettoken:${await sha256Hex(token)}`,
      JSON.stringify({ accountId, expiresAt: now + RESET_TOKEN_TTL_SEC * 1000 }),
      { expirationTtl: RESET_TOKEN_TTL_SEC },
    );
    return json(200, { ok: true, resetToken: token, expiresIn: RESET_TOKEN_TTL_SEC });
  }

  return json(404, { error: 'not_found' });
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });

    const url = new URL(request.url);
    let pathname;
    try {
      pathname = decodeURIComponent(url.pathname);
    } catch {
      return json(400, { error: 'bad_request' });
    }

    if (pathname.startsWith('/v1/account/reset/')) {
      try {
        return await handleReset(request, env, url);
      } catch {
        return json(500, { error: 'server_error' });
      }
    }

    if (request.method === 'GET' && pathname === '/health') {
      return json(200, { ok: true, service: 'vela-sync', version: 1 });
    }

    const m = pathname.match(/^\/v1\/sync\/([a-f0-9]{64})$/);
    if (!m) return json(404, { error: 'not_found' });
    const accountId = m[1];
    const key = `sync:${accountId}`;

    if (request.method === 'PUT' && request.headers.get('X-Vela-Reset')) {
      return handleResetPut(request, env, accountId, key);
    }

    const auth = request.headers.get('X-Vela-Auth') || '';
    if (!auth || auth.length > 256) return json(401, { error: 'unauthorized' });
    const authHash = await sha256Hex(auth);

    if (request.method === 'GET') {
      const record = await env.VELA_SYNC.get(key, 'json');
      if (!record) return json(404, { error: 'not_found' });
      if (!safeEqual(record.authHash, authHash)) return json(401, { error: 'unauthorized' });
      return json(200, {
        revision: record.revision,
        updatedAt: record.updatedAt,
        deviceName: record.deviceName || null,
        blob: record.blob,
      });
    }

    if (request.method === 'PUT') {
      const declaredLength = Number(request.headers.get('content-length') || '0');
      if (declaredLength > MAX_BODY_BYTES) return json(413, { error: 'payload_too_large' });
      let body;
      try {
        body = await request.json();
      } catch {
        return json(400, { error: 'bad_json' });
      }
      if (!body || typeof body.blob !== 'string' || body.blob.length < 20) return json(400, { error: 'missing_blob' });
      if (body.blob.length > MAX_BLOB_CHARS) return json(413, { error: 'payload_too_large' });
      const deviceName = typeof body.deviceName === 'string' ? body.deviceName.slice(0, 64) : null;
      // Optional auth rotation (newer KDF migration), authenticated with the current token.
      const rotatedAuth = typeof body.authToken === 'string' && body.authToken.length > 0 && body.authToken.length <= 256 ? body.authToken : null;

      const existing = await env.VELA_SYNC.get(key, 'json');
      const now = Date.now();
      let record;
      if (existing) {
        if (!safeEqual(existing.authHash, authHash)) return json(401, { error: 'unauthorized' });
        record = {
          ...existing,
          revision: (existing.revision || 0) + 1,
          blob: body.blob,
          updatedAt: now,
          deviceName: deviceName || existing.deviceName || null,
          authHash: rotatedAuth ? await sha256Hex(rotatedAuth) : existing.authHash,
        };
      } else {
        record = { authHash, blob: body.blob, revision: 1, createdAt: now, updatedAt: now, deviceName };
      }
      await env.VELA_SYNC.put(key, JSON.stringify(record));
      return json(existing ? 200 : 201, { revision: record.revision, updatedAt: record.updatedAt, deviceName: record.deviceName || null });
    }

    if (request.method === 'DELETE') {
      const record = await env.VELA_SYNC.get(key, 'json');
      if (!record) return json(404, { error: 'not_found' });
      if (!safeEqual(record.authHash, authHash)) return json(401, { error: 'unauthorized' });
      await env.VELA_SYNC.delete(key);
      return json(200, { ok: true });
    }

    return json(405, { error: 'method_not_allowed' });
  },
};

/// Password-reset upload: authenticated by a one-time reset token instead of
/// the old password's auth token. Replaces the cloud copy and auth hash with
/// the new key material (derived on the client from the new password).
async function handleResetPut(request, env, accountId, key) {
  const resetToken = request.headers.get('X-Vela-Reset') || '';
  if (!resetToken || resetToken.length > 256) return json(401, { error: 'invalid_reset_token' });
  const tokenKey = `resettoken:${await sha256Hex(resetToken)}`;
  const tokenRec = await env.VELA_SYNC.get(tokenKey, 'json');
  if (!tokenRec || tokenRec.accountId !== accountId || !(tokenRec.expiresAt > Date.now())) {
    return json(401, { error: 'invalid_reset_token' });
  }
  let body;
  try {
    body = await request.json();
  } catch {
    return json(400, { error: 'bad_json' });
  }
  if (!body || typeof body.blob !== 'string' || body.blob.length < 20) return json(400, { error: 'missing_blob' });
  if (body.blob.length > MAX_BLOB_CHARS) return json(413, { error: 'payload_too_large' });
  const newAuth = typeof body.authToken === 'string' && body.authToken.length > 0 && body.authToken.length <= 256 ? body.authToken : null;
  if (!newAuth) return json(400, { error: 'missing_auth_token' });
  const deviceName = typeof body.deviceName === 'string' ? body.deviceName.slice(0, 64) : null;
  await env.VELA_SYNC.delete(tokenKey);
  const existing = await env.VELA_SYNC.get(key, 'json');
  const now = Date.now();
  const newHash = await sha256Hex(newAuth);
  const record = existing
    ? { ...existing, revision: (existing.revision || 0) + 1, blob: body.blob, updatedAt: now, deviceName: deviceName || existing.deviceName || null, authHash: newHash }
    : { authHash: newHash, blob: body.blob, revision: 1, createdAt: now, updatedAt: now, deviceName };
  await env.VELA_SYNC.put(key, JSON.stringify(record));
  return json(existing ? 200 : 201, { revision: record.revision, updatedAt: record.updatedAt, deviceName: record.deviceName || null });
}
