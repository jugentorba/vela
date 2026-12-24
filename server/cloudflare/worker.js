// Vela sync backend for Cloudflare Workers + KV.
// Stores only opaque client-encrypted blobs. See server/README.md for deploy steps.

const MAX_BODY_BYTES = 4 * 1024 * 1024;
const MAX_BLOB_CHARS = 3_500_000;
const ACCOUNT_ID_RE = /^[a-f0-9]{64}$/;

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Content-Type, X-Vela-Auth',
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

    if (request.method === 'GET' && pathname === '/health') {
      return json(200, { ok: true, service: 'vela-sync', version: 1 });
    }

    const m = pathname.match(/^\/v1\/sync\/([a-f0-9]{64})$/);
    if (!m) return json(404, { error: 'not_found' });
    const accountId = m[1];
    const key = `sync:${accountId}`;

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
