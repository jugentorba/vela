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
//   GET    /v1/sync/:accountId      (header X-Vela-Auth)
//   PUT    /v1/sync/:accountId      (header X-Vela-Auth, body { blob, deviceName? })
//   DELETE /v1/sync/:accountId      (header X-Vela-Auth)

import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PORT = Number(process.env.PORT || 8787);
const HOST = process.env.HOST || '0.0.0.0';
const DATA_FILE = process.env.DATA_FILE || path.join(__dirname, '..', 'data', 'sync-store.json');
const MAX_BODY_BYTES = 4 * 1024 * 1024;
const MAX_BLOB_CHARS = 3_500_000;
const ACCOUNT_ID_RE = /^[a-f0-9]{64}$/;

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

function sendJson(res, status, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(body),
    'Cache-Control': 'no-store',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type, X-Vela-Auth',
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
    'Access-Control-Allow-Headers': 'Content-Type, X-Vela-Auth',
    'Access-Control-Allow-Methods': 'GET, PUT, DELETE, OPTIONS',
    'Access-Control-Max-Age': '600',
  });
  res.end();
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

  if (req.method === 'GET' && pathname === '/health') {
    return sendJson(res, 200, { ok: true, service: 'vela-sync', version: 1 });
  }

  const m = pathname.match(/^\/v1\/sync\/([a-f0-9]{64})$/);
  if (!m) return sendJson(res, 404, { error: 'not_found' });
  const accountId = m[1];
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
    let body;
    try {
      body = JSON.parse(await readBody(req));
    } catch (err) {
      return sendJson(res, err.statusCode === 413 ? 413 : 400, { error: err.statusCode === 413 ? 'payload_too_large' : 'bad_json' });
    }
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
  console.log('');
});
