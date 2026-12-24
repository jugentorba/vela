#!/usr/bin/env node
// Vela — local development test addon.
// DEV ONLY: never bundle this server, its manifest, or its media with the app.
// It serves locally generated test-pattern clips over HTTP so the full
// browse -> detail -> auto-pick -> play -> subtitles -> resume flow can be
// tested without touching any third-party content.

import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PORT = Number(process.env.PORT || 8899);
const HOST = process.env.HOST || '0.0.0.0';

const MEDIA_DIR = path.join(__dirname, 'media');
const POSTER_DIR = path.join(__dirname, 'posters');
const SUBS_DIR = path.join(__dirname, 'subs');

const sizeOf = (name) => fs.statSync(path.join(MEDIA_DIR, name)).size;
const SIZE_1080 = sizeOf('vela-orbit-1080.mp4');
const SIZE_720 = sizeOf('vela-orbit-720.mp4');
const SIZE_MULTI = sizeOf('vela-multi-audio.mp4');

const MOVIES = {
  'vela-orbit': {
    name: 'The Quiet Orbit',
    releaseInfo: '2024',
    poster: 'orbit.jpg',
    imdbRating: 8.1,
    runtime: '1h 52m',
    genres: ['Sci-Fi', 'Drama'],
    cast: ['Mara Voss', 'Elias Renn', 'Toma Ikeda'],
    description:
      'A lonely station keeper picks up a signal that should not exist. As the orbit decays, she has one night to decide whether to answer it.',
  },
  'vela-ember': {
    name: 'Ember Coast',
    releaseInfo: '2022',
    poster: 'ember.jpg',
    imdbRating: 7.4,
    runtime: '1h 55m',
    genres: ['Drama', 'Mystery'],
    cast: ['Ines Calder', 'Dev Malik'],
    description:
      'On a smoky shoreline where the map ends, an old lighthouse keeps broadcasting a memory the town agreed to forget.',
  },
  'vela-multi': {
    name: 'Twin Voices',
    releaseInfo: '2025',
    poster: 'orbit.jpg',
    imdbRating: 7.7,
    runtime: '8s test clip',
    genres: ['Test', 'Multi-audio'],
    cast: ['Test Tone'],
    description:
      'An 8-second test pattern with two audio tracks (English / Spanish) used to verify audio-track selection and external-player handoff.',
  },
  'vela-moons': {
    name: 'Paper Moons',
    releaseInfo: '2023',
    poster: 'moons.jpg',
    imdbRating: 7.9,
    runtime: '1h 41m',
    genres: ['Adventure', 'Family'],
    cast: ['Noa Lind', 'Pip Arden'],
    description:
      'Two siblings build a paper lantern fleet and set off across a lake to bring their grandfather home before sunrise.',
  },
};

const SERIES = {
  'vela-show': {
    name: 'Vela Test Show',
    releaseInfo: '2026',
    poster: 'show.jpg',
    imdbRating: 8.6,
    runtime: '~24m per episode',
    genres: ['Sci-Fi', 'Test Pattern'],
    cast: ['Test Pattern Players'],
    description:
      'A tiny series used to test episode lists, per-episode progress, and next-episode auto selection inside Vela.',
    videos: [1, 2, 3].map((ep) => ({
      id: `vela-show:1:${ep}`,
      season: 1,
      episode: ep,
      title: ['Pilot', 'Second Signal', 'Third Light'][ep - 1],
      released: `2026-12-0${ep}`,
      overview: `Test episode ${ep}: locally generated test pattern with a short set of subtitle cues.`,
    })),
  },
};

function baseUrl(req) {
  const host = req.headers.host || `localhost:${PORT}`;
  return `http://${host}`;
}

function sendJson(res, payload, status = 200) {
  const body = JSON.stringify(payload, null, 2);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(body),
    'Access-Control-Allow-Origin': '*',
    'Cache-Control': 'no-store',
  });
  res.end(body);
}

function sendBuffer(res, buffer, contentType, status = 200) {
  res.writeHead(status, {
    'Content-Type': contentType,
    'Content-Length': buffer.length,
    'Access-Control-Allow-Origin': '*',
    'Cache-Control': 'no-store',
  });
  res.end(buffer);
}

function manifest(base) {
  return {
    id: 'app.vela.testaddon',
    version: '1.0.0',
    name: 'Vela Test Addon',
    description: 'Development-only local addon. Serves test-pattern clips generated on this computer. Never ship this addon with the app.',
    types: ['movie', 'series'],
    resources: ['catalog', 'meta', 'stream', 'subtitles'],
    idPrefixes: ['vela-'],
    catalogs: [
      {
        type: 'movie',
        id: 'vela-movies',
        name: 'Vela Test Films',
        extra: [{ name: 'search', isRequired: false }],
      },
      {
        type: 'series',
        id: 'vela-series',
        name: 'Vela Test Series',
        extra: [{ name: 'search', isRequired: false }],
      },
    ],
  };
}

function catalogMeta(base, type, id, data) {
  return {
    id,
    type,
    name: data.name,
    poster: `${base}/posters/${data.poster}`,
    posterShape: 'poster',
    releaseInfo: data.releaseInfo,
    description: data.description,
    imdbRating: data.imdbRating,
  };
}

function metaObject(base, type, id) {
  if (type === 'movie' && MOVIES[id]) {
    const m = MOVIES[id];
    return {
      id,
      type: 'movie',
      name: m.name,
      poster: `${base}/posters/${m.poster}`,
      background: `${base}/posters/${m.poster}`,
      releaseInfo: m.releaseInfo,
      description: m.description,
      imdbRating: m.imdbRating,
      runtime: m.runtime,
      genres: m.genres,
      cast: m.cast,
    };
  }
  if (type === 'series' && SERIES[id]) {
    const s = SERIES[id];
    return {
      id,
      type: 'series',
      name: s.name,
      poster: `${base}/posters/${s.poster}`,
      background: `${base}/posters/${s.poster}`,
      releaseInfo: s.releaseInfo,
      description: s.description,
      imdbRating: s.imdbRating,
      runtime: s.runtime,
      genres: s.genres,
      cast: s.cast,
      videos: s.videos.map((v) => ({
        ...v,
        thumbnail: `${base}/posters/${s.poster}`,
      })),
    };
  }
  return null;
}

function parseExtras(raw) {
  const extras = {};
  if (!raw) return extras;
  for (const part of raw.split('&')) {
    const i = part.indexOf('=');
    if (i <= 0) continue;
    const key = part.slice(0, i);
    const value = part.slice(i + 1);
    try {
      extras[key] = decodeURIComponent(value);
    } catch {
      extras[key] = value;
    }
  }
  return extras;
}

function handleCatalog(pathname, base, res) {
  const m = pathname.match(/^\/catalog\/(movie|series)\/([^/]+?)(?:\/(.*?))?\.json$/);
  if (!m) return sendJson(res, { error: 'Unknown catalog' }, 404);
  const [, type, catalogId, extraRaw] = m;
  const extras = parseExtras(extraRaw);
  const search = (extras.search || '').trim().toLowerCase();

  let metas = [];
  if (type === 'movie' && catalogId === 'vela-movies') {
    metas = Object.entries(MOVIES).map(([id, data]) => catalogMeta(base, 'movie', id, data));
  } else if (type === 'series' && catalogId === 'vela-series') {
    metas = Object.entries(SERIES).map(([id, data]) => catalogMeta(base, 'series', id, data));
  } else {
    return sendJson(res, { metas: [] });
  }

  if (search) {
    metas = metas.filter((item) => item.name.toLowerCase().includes(search));
  }
  return sendJson(res, { metas });
}

function handleMeta(pathname, base, res) {
  const m = pathname.match(/^\/meta\/(movie|series)\/([^/]+)\.json$/);
  if (!m) return sendJson(res, { error: 'Unknown meta' }, 404);
  const [, type, id] = m;
  const meta = metaObject(base, type, id);
  if (!meta) return sendJson(res, { error: 'Unknown meta' }, 404);
  return sendJson(res, { meta });
}

function xmltvTime(date) {
  const p = (n) => String(n).padStart(2, '0');
  return `${date.getUTCFullYear()}${p(date.getUTCMonth() + 1)}${p(date.getUTCDate())}${p(date.getUTCHours())}${p(date.getUTCMinutes())}${p(date.getUTCSeconds())} +0000`;
}

// Dev-only XMLTV guide generated around the current time so "Now" and "Next"
// always have listings when testing Live TV.
function testEpg() {
  const channelDefs = [
    ['aurora-news', 'Aurora News', ['Evening Briefing', 'World Tonight', 'Late Desk', 'Morning Report']],
    ['sport-one', 'Sport One', ['Matchday Live', 'Post-Match', 'Classic Finals', 'Training Day']],
    ['cinema-plus', 'Cinema Plus', ['The Quiet Orbit', 'Ember Coast', 'Paper Moons', 'After Hours']],
    ['deep-science', 'Deep Science', ['Cosmos', 'Ocean Floor', 'Deep Time', 'Night Sky']],
    ['kids-island', 'Kids Island', ['Treehouse', 'Paper Boats', 'Moon Garden', 'Story Corner']],
    ['music-box', 'Music Box', ['Live Sessions', 'Top 20 Countdown', 'Unplugged', 'Late Mix']],
  ];
  const now = new Date();
  const slotMs = 60 * 60 * 1000;
  const startMs = Math.floor(now.getTime() / (30 * 60 * 1000)) * 30 * 60 * 1000 - 2 * slotMs + 15 * 60 * 1000;
  const lines = ['<?xml version="1.0" encoding="UTF-8"?>', '<tv generator-info-name="Vela Test Addon">'];
  for (const [id, name] of channelDefs) {
    lines.push(`  <channel id="${id}"><display-name>${name}</display-name></channel>`);
  }
  for (const [id, , titles] of channelDefs) {
    for (let i = 0; i < 8; i++) {
      const start = new Date(startMs + i * slotMs);
      const stop = new Date(start.getTime() + slotMs);
      const title = titles[i % titles.length];
      lines.push(
        `  <programme start="${xmltvTime(start)}" stop="${xmltvTime(stop)}" channel="${id}">` +
          `<title>${title}</title>` +
          `<desc>Locally generated test listing for ${title}.</desc>` +
          `<category>Test</category>` +
          `</programme>`,
      );
    }
  }
  lines.push('</tv>');
  return lines.join('\n') + '\n';
}

// ---------------------------------------------------------------------------
// Dev-only Xtream-compatible mock API (username: demo, password: secret)
// ---------------------------------------------------------------------------
const XTREAM_USER = 'demo';
const XTREAM_PASS = 'secret';
const XTREAM_CATEGORIES = [
  ['1', 'News'],
  ['2', 'Sports'],
  ['3', 'Movies'],
  ['4', 'Documentary'],
  ['5', 'Kids'],
  ['6', 'Music'],
];
const XTREAM_STREAMS = [
  ['101', 'Aurora News', '1', 'aurora-news', 'orbit.jpg'],
  ['102', 'Sport One', '2', 'sport-one', 'ember.jpg'],
  ['103', 'Cinema Plus', '3', 'cinema-plus', 'moons.jpg'],
  ['104', 'Deep Science', '4', 'deep-science', 'show.jpg'],
  ['105', 'Kids Island', '5', 'kids-island', 'orbit.jpg'],
  ['106', 'Music Box', '6', 'music-box', 'ember.jpg'],
];

function xtreamAuthOk(searchParams) {
  return searchParams.get('username') === XTREAM_USER && searchParams.get('password') === XTREAM_PASS;
}

function handleXtreamApi(req, res, url, base) {
  const q = url.searchParams;
  if (!xtreamAuthOk(q)) {
    return sendJson(res, { user_info: { auth: 0, status: 'Disabled' } });
  }
  const action = q.get('action');
  if (!action) {
    return sendJson(res, {
      user_info: {
        username: XTREAM_USER,
        password: XTREAM_PASS,
        auth: 1,
        status: 'Active',
        exp_date: null,
        is_trial: '0',
        active_cons: '1',
        created_at: '1700000000',
        max_connections: '1',
      },
      server_info: {
        url: new URL(base).hostname,
        port: new URL(base).port || '80',
        server_protocol: 'http',
        timezone: 'UTC',
      },
    });
  }
  if (action === 'get_live_categories') {
    return sendJson(res, XTREAM_CATEGORIES.map(([id, name]) => ({ category_id: id, category_name: name, parent_id: 0 })));
  }
  if (action === 'get_live_streams') {
    return sendJson(
      res,
      XTREAM_STREAMS.map(([id, name, category, epgId, poster], index) => ({
        num: index + 1,
        name,
        stream_type: 'live',
        stream_id: id,
        stream_icon: `${base}/posters/${poster}`,
        epg_channel_id: epgId,
        added: '1700000000',
        category_id: category,
        custom_sid: '',
        tv_archive: 0,
        direct_source: '',
        tv_archive_duration: 0,
      })),
    );
  }
  if (action === 'get_vod_categories') {
    return sendJson(res, [
      { category_id: '1', category_name: 'Films', parent_id: 0 },
      { category_id: '2', category_name: 'Sci-Fi', parent_id: 0 },
    ]);
  }
  if (action === 'get_vod_streams') {
    return sendJson(res, [
      { num: 1, name: 'The Quiet Orbit', stream_type: 'movie', stream_id: 201, stream_icon: `${base}/posters/orbit.jpg`, rating: '8.1', added: '1700000000', category_id: '1', container_extension: 'mp4' },
      { num: 2, name: 'Ember Coast', stream_type: 'movie', stream_id: 202, stream_icon: `${base}/posters/ember.jpg`, rating: '7.2', added: '1700000000', category_id: '2', container_extension: 'mp4' },
    ]);
  }
  if (action === 'get_series_categories') {
    return sendJson(res, [{ category_id: '10', category_name: 'Shows', parent_id: 0 }]);
  }
  if (action === 'get_series') {
    return sendJson(res, [
      { series_id: 301, name: 'Vela Test Show', cover: `${base}/posters/show.jpg`, category_id: '10', rating: '8.0', plot: 'A test series for Vela.' },
    ]);
  }
  if (action === 'get_series_info') {
    if (q.get('series_id') !== '301') return sendJson(res, { episodes: {} });
    return sendJson(res, {
      seasons: [{ season_number: 1 }],
      info: { name: 'Vela Test Show', cover: `${base}/posters/show.jpg`, plot: 'A test series for Vela.' },
      episodes: {
        '1': [
          { id: '401', episode_num: 1, title: 'Pilot', container_extension: 'mp4', season: 1, rating: '8.0' },
          { id: '402', episode_num: 2, title: 'Second Signal', container_extension: 'mp4', season: 1, rating: '7.8' },
        ],
      },
    });
  }
  return sendJson(res, []);
}

function handleXtreamVodStream(req, res, pathname) {
  const m = pathname.match(/^\/(movie|series)\/([^/]+)\/([^/]+)\/([^/]+)\.([a-z0-9]+)$/i);
  if (!m) return sendJson(res, { error: 'Not found' }, 404);
  let user; let pass; let kind; let id;
  try {
    kind = m[1]; user = decodeURIComponent(m[2]); pass = decodeURIComponent(m[3]); id = decodeURIComponent(m[4]);
  } catch {
    return sendJson(res, { error: 'Bad request' }, 400);
  }
  if (user !== XTREAM_USER || pass !== XTREAM_PASS) return sendJson(res, { error: 'Forbidden' }, 403);
  if (kind === 'movie' && (id === '201' || id === '202')) return serveMedia(req, res, path.join(MEDIA_DIR, 'vela-orbit-720.mp4'));
  if (kind === 'series' && (id === '401' || id === '402')) return serveMedia(req, res, path.join(MEDIA_DIR, 'vela-short.mp4'));
  return sendJson(res, { error: 'Not found' }, 404);
}

function handleXtreamLive(res, pathname, base) {
  // /live/<user>/<pass>/<streamId>.m3u8
  const m = pathname.match(/^\/live\/([^/]+)\/([^/]+)\/([^/]+)\.m3u8$/);
  if (!m) return sendJson(res, { error: 'Not found' }, 404);
  let user;
  let pass;
  let streamId;
  try {
    user = decodeURIComponent(m[1]);
    pass = decodeURIComponent(m[2]);
    streamId = decodeURIComponent(m[3]);
  } catch {
    return sendJson(res, { error: 'Bad request' }, 400);
  }
  if (user !== XTREAM_USER || pass !== XTREAM_PASS || !XTREAM_STREAMS.some(([id]) => id === streamId)) {
    return sendJson(res, { error: 'Forbidden' }, 403);
  }
  const source = fs.readFileSync(path.join(MEDIA_DIR, 'hls', 'vela.m3u8'), 'utf8');
  const rewritten = source
    .split('\n')
    .map((line) => (/^seg\d+\.ts\s*$/.test(line.trim()) ? `${base}/hls/${line.trim()}` : line))
    .join('\n');
  const body = Buffer.from(rewritten, 'utf8');
  res.writeHead(200, {
    'Content-Type': 'application/vnd.apple.mpegurl',
    'Content-Length': body.length,
    'Access-Control-Allow-Origin': '*',
    'Cache-Control': 'no-store',
  });
  return res.end(body);
}

function streamsFor(base, type, id) {
  const isSeries = type === 'series';
  const known = isSeries ? id === 'vela-show' || id.startsWith('vela-show:') : Boolean(MOVIES[id]);
  if (!known) return [];

  const epParts = id.match(/:(\d+):(\d+)$/);
  const epTag = epParts ? ` S${String(epParts[1]).padStart(2, '0')}E${String(epParts[2]).padStart(2, '0')}` : '';
  const slug = id.replace(/[^a-z0-9]+/gi, '-').replace(/^-+|-+$/g, '');
  // Series test episodes use a 4-second clip so auto-next can be tested quickly;
  // films keep the full 24-second test clips.
  const media1080 = isSeries ? `${base}/media/vela-short.mp4` : `${base}/media/vela-orbit-1080.mp4`;
  const media720 = isSeries ? `${base}/media/vela-short.mp4` : `${base}/media/vela-orbit-720.mp4`;
  const streams = [];

  // Multi-audio test clip: a single source with English and Spanish tracks.
  if (id === 'vela-multi') {
    return [
      {
        name: 'Vela Test\nMulti-audio',
        title: `Vela Multi-Audio Test 720p${epTag}`,
        description: 'Test pattern · two audio tracks (English / Spanish) · H.264 + AAC',
        url: `${base}/media/vela-multi-audio.mp4`,
        behaviorHints: {
          filename: 'vela.multi.audio.720p.mp4',
          videoSize: SIZE_MULTI,
          bingeGroup: 'vela-test-multi',
        },
      },
    ];
  }

  // Failover test: a high-ranked "2160p REMUX" link that is intentionally dead.
  // The app should try it, fail, and fall back to the working source without user input.
  if (id === 'vela-orbit') {
    streams.push({
      name: 'Vela Test\nFailover test',
      title: `Vela Test Clip 2160p REMUX (dead link — tests fast fallback)${epTag}`,
      description: 'Intentionally missing file. Vela should fall back automatically.',
      url: `${base}/media/does-not-exist-2160.mp4`,
      behaviorHints: {
        filename: `vela.orbit.2024.2160p.remux.mkv`,
        videoSize: 41_234_567_890,
        bingeGroup: 'vela-orbit-2160',
      },
    });
  }

  streams.push({
    name: 'Vela Test\n1080p',
    title: `Vela Test Clip 1080p WEB-DL${epTag}`,
    description: 'Local test pattern · H.264 + AAC · seekable MP4',
    url: media1080,
    behaviorHints: {
      filename: `vela.test.${slug}.1080p.web-dl.mp4`,
      videoSize: SIZE_1080,
      bingeGroup: `vela-test-1080-${id}`,
    },
  });

  streams.push({
    name: 'Vela Test\n720p',
    title: `Vela Test Clip 720p WEB${epTag}`,
    description: 'Local test pattern · lighter stream',
    url: media720,
    behaviorHints: {
      filename: `vela.test.${slug}.720p.web.mp4`,
      videoSize: SIZE_720,
      bingeGroup: `vela-test-720-${id}`,
    },
  });

  streams.push({
    name: 'Torrent test',
    title: 'Torrent-only example (intentionally unsupported)',
    infoHash: '0123456789abcdef0123456789abcdef01234567',
    fileIdx: 0,
  });

  return streams;
}

function handleStream(pathname, base, res) {
  const m = pathname.match(/^\/stream\/(movie|series)\/([^/]+)\.json$/);
  if (!m) return sendJson(res, { error: 'Unknown stream' }, 404);
  const [, type, id] = m;
  return sendJson(res, { streams: streamsFor(base, type, id) });
}

function handleSubtitles(pathname, base, res) {
  const m = pathname.match(/^\/subtitles\/(movie|series)\/([^/]+)\.json$/);
  if (!m) return sendJson(res, { error: 'Unknown subtitles' }, 404);
  const [, type, id] = m;
  const known = type === 'series' ? id === 'vela-show' || id.startsWith('vela-show:') : Boolean(MOVIES[id]);
  if (!known) return sendJson(res, { subtitles: [] });
  return sendJson(res, {
    subtitles: [
      { id: 'en', lang: 'English', url: `${base}/subs/en.srt` },
      { id: 'es', lang: 'Español', url: `${base}/subs/es.srt` },
    ],
  });
}

function serveFile(req, res, filePath, contentType) {
  if (!fs.existsSync(filePath)) {
    return sendJson(res, { error: 'Not found' }, 404);
  }
  const stat = fs.statSync(filePath);
  const head = req.method === 'HEAD';
  res.writeHead(200, {
    'Content-Type': contentType,
    'Content-Length': stat.size,
    'Access-Control-Allow-Origin': '*',
    'Cache-Control': 'public, max-age=3600',
  });
  if (head) return res.end();
  fs.createReadStream(filePath).pipe(res);
}

function serveMedia(req, res, filePath) {
  if (!fs.existsSync(filePath)) {
    return sendJson(res, { error: 'Not found' }, 404);
  }
  const stat = fs.statSync(filePath);
  const size = stat.size;
  const rangeHeader = req.headers.range;
  const baseHeaders = {
    'Content-Type': 'video/mp4',
    'Accept-Ranges': 'bytes',
    'Access-Control-Allow-Origin': '*',
    'Cache-Control': 'public, max-age=3600',
  };

  if (!rangeHeader) {
    res.writeHead(200, { ...baseHeaders, 'Content-Length': size });
    if (req.method === 'HEAD') return res.end();
    fs.createReadStream(filePath).pipe(res);
    return;
  }

  const match = /^bytes=(\d*)-(\d*)$/.exec(rangeHeader.trim());
  if (!match) {
    res.writeHead(416, { 'Content-Range': `bytes */${size}`, 'Access-Control-Allow-Origin': '*' });
    return res.end();
  }
  let start;
  let end;
  if (match[1] === '' && match[2] !== '') {
    const suffix = Number(match[2]);
    start = Math.max(0, size - suffix);
    end = size - 1;
  } else {
    start = Number(match[1]);
    end = match[2] === '' ? size - 1 : Number(match[2]);
  }
  if (!Number.isFinite(start) || !Number.isFinite(end) || start > end || start >= size) {
    res.writeHead(416, { 'Content-Range': `bytes */${size}`, 'Access-Control-Allow-Origin': '*' });
    return res.end();
  }
  end = Math.min(end, size - 1);
  res.writeHead(206, {
    ...baseHeaders,
    'Content-Range': `bytes ${start}-${end}/${size}`,
    'Content-Length': end - start + 1,
  });
  if (req.method === 'HEAD') return res.end();
  fs.createReadStream(filePath, { start, end }).pipe(res);
}

const MIME = {
  '.srt': 'text/plain; charset=utf-8',
  '.vtt': 'text/vtt; charset=utf-8',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.png': 'image/png',
  '.mp4': 'video/mp4',
  '.m3u8': 'application/vnd.apple.mpegurl',
  '.ts': 'video/mp2t',
};

// Dev-only M3U playlist used to test Live TV. Every channel points at the
// locally generated HLS stream (public-domain-style test pattern).
function testPlaylist(base) {
  const channels = [
    ['aurora-news', 'Aurora News', 'News', 'orbit.jpg'],
    ['sport-one', 'Sport One', 'Sports', 'ember.jpg'],
    ['cinema-plus', 'Cinema Plus', 'Movies', 'moons.jpg'],
    ['deep-science', 'Deep Science', 'Documentary', 'show.jpg'],
    ['kids-island', 'Kids Island', 'Kids', 'orbit.jpg'],
    ['music-box', 'Music Box', 'Music', 'ember.jpg'],
  ];
  const lines = [`#EXTM3U x-tvg-url="${base}/epg.xml"`];
  for (const [id, name, group, poster] of channels) {
    lines.push(
      `#EXTINF:-1 tvg-id="${id}" tvg-name="${name}" tvg-logo="${base}/posters/${poster}" group-title="${group}",${name}`,
    );
    lines.push(`${base}/hls/vela.m3u8`);
  }
  return lines.join('\n') + '\n';
}

function handleJellyfin(req, res, requestUrl, pathname) {
  const m = pathname.match(/^\/(jellyfin|emby)(\/.*)$/);
  if (!m) return false;
  const rest = m[2];
  if (req.method === 'POST' && rest === '/Users/AuthenticateByName') {
    let body = '';
    req.on('data', (c) => { body += c; });
    req.on('end', () => {
      let parsed = {};
      try { parsed = JSON.parse(body || '{}'); } catch {}
      if (parsed.Username === 'demo' && parsed.Pw === 'secret') {
        return sendJson(res, { AccessToken: 'test-token', User: { Id: 'user-1' } });
      }
      res.writeHead(401, { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' });
      res.end(JSON.stringify({ error: 'Unauthorized' }));
    });
    return true;
  }
  const token = requestUrl.searchParams.get('api_key') || req.headers['x-emby-token'];
  if (req.method === 'GET' && rest === '/Users/user-1/Items') {
    if (token !== 'test-token') {
      res.writeHead(401, { 'Content-Type': 'application/json' });
      return res.end('{"error":"Unauthorized"}'), true;
    }
    sendJson(res, {
      Items: [
        { Id: 'movie-1', Name: 'The Quiet Orbit', Type: 'Movie', ProductionYear: 2024, ImageTags: { Primary: 'x' } },
        { Id: 'ep-1', Name: 'Pilot', Type: 'Episode', SeriesName: 'Vela Test Show', ParentIndexNumber: 1, IndexNumber: 1, ProductionYear: 2024, ImageTags: { Primary: 'x' } },
      ],
    });
    return true;
  }
  if (req.method === 'GET' && /^\/Items\/[^/]+\/Images\/Primary$/.test(rest)) {
    serveFile(req, res, path.join(POSTER_DIR, 'orbit.jpg'), 'image/jpeg');
    return true;
  }
  if (req.method === 'GET' && /^\/Videos\/[^/]+\/stream$/.test(rest)) {
    if (token !== 'test-token') {
      res.writeHead(401);
      return res.end(), true;
    }
    const ep = rest.includes('ep-1');
    serveMedia(req, res, path.join(MEDIA_DIR, ep ? 'vela-short.mp4' : 'vela-orbit-720.mp4'));
    return true;
  }
  sendJson(res, { error: 'Not found' }, 404);
  return true;
}

const server = http.createServer((req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, HEAD, OPTIONS',
      'Access-Control-Allow-Headers': 'Range, Content-Type, Accept',
    });
    return res.end();
  }

  let pathname;
  let requestUrl;
  try {
    requestUrl = new URL(req.url, `http://${req.headers.host || `localhost:${PORT}`}`);
    pathname = decodeURIComponent(requestUrl.pathname);
  } catch {
    return sendJson(res, { error: 'Bad request' }, 400);
  }

  const base = baseUrl(req);
  console.log(`${req.method} ${pathname}`);

  if (req.method === 'PROPFIND' && (pathname === '/dav' || pathname.startsWith('/dav/'))) {
    const expectedAuth = 'Basic ' + Buffer.from('demo:secret').toString('base64');
    if (req.headers.authorization !== expectedAuth) {
      res.writeHead(401, {
        'Content-Type': 'application/xml; charset=utf-8',
        'WWW-Authenticate': 'Basic realm="Vela Test WebDAV"',
      });
      return res.end('<?xml version="1.0"?><d:error xmlns:d="DAV:"><d:need-privileges/></d:error>');
    }
    const folder = pathname.endsWith('/') ? pathname : pathname + '/';
    const davResponse = (href, name, isDir, size) =>
      `<d:response><d:href>${href}</d:href><d:propstat><d:prop>` +
      `<d:displayname>${name}</d:displayname>` +
      `<d:resourcetype>${isDir ? '<d:collection/>' : ''}</d:resourcetype>` +
      `${size != null ? `<d:getcontentlength>${size}</d:getcontentlength>` : ''}` +
      `</d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>`;
    let parts = '';
    if (folder === '/dav/') {
      parts = davResponse('/dav/', 'dav', true) +
        davResponse('/dav/Movies/', 'Movies', true) +
        davResponse('/dav/Shows/', 'Shows', true) +
        davResponse('/dav/readme.txt', 'readme.txt', false, 42);
    } else if (folder === '/dav/Movies/') {
      parts = davResponse('/dav/Movies/', 'Movies', true) +
        davResponse('/media/vela-orbit-720.mp4', 'The Quiet Orbit.mp4', false, 123456);
    } else if (folder === '/dav/Shows/') {
      parts = davResponse('/dav/Shows/', 'Shows', true) +
        davResponse('/media/vela-short.mp4', 'Vela Short Clip.mp4', false, 65432);
    } else {
      res.writeHead(404, { 'Content-Type': 'application/xml; charset=utf-8' });
      return res.end('<?xml version="1.0"?><d:error xmlns:d="DAV:"><d:resource-must-be-null/></d:error>');
    }
    const body = `<?xml version="1.0" encoding="utf-8"?>\n<d:multistatus xmlns:d="DAV:">${parts}</d:multistatus>`;
    res.writeHead(207, {
      'Content-Type': 'application/xml; charset=utf-8',
      'Content-Length': Buffer.byteLength(body),
      'DAV': '1,2',
      'Access-Control-Allow-Origin': '*',
    });
    return res.end(body);
  }
  if (handleJellyfin(req, res, requestUrl, pathname)) return;
  if (pathname === '/player_api.php') return handleXtreamApi(req, res, requestUrl, base);
  if (pathname === '/xmltv.php') {
    if (!xtreamAuthOk(requestUrl.searchParams)) return sendJson(res, { error: 'Forbidden' }, 403);
    const body = testEpg();
    res.writeHead(200, {
      'Content-Type': 'application/xml; charset=utf-8',
      'Content-Length': Buffer.byteLength(body),
      'Access-Control-Allow-Origin': '*',
      'Cache-Control': 'no-store',
    });
    return res.end(body);
  }
  if (pathname.startsWith('/live/')) return handleXtreamLive(res, pathname, base);
  if (pathname.startsWith('/movie/') || pathname.startsWith('/series/')) return handleXtreamVodStream(req, res, pathname);

  if (pathname === '/manifest.json') return sendJson(res, manifest(base));
  if (pathname === '/epg.xml') {
    const body = testEpg();
    res.writeHead(200, {
      'Content-Type': 'application/xml; charset=utf-8',
      'Content-Length': Buffer.byteLength(body),
      'Access-Control-Allow-Origin': '*',
      'Cache-Control': 'no-store',
    });
    return res.end(body);
  }
  if (pathname === '/playlist.m3u') {
    const body = testPlaylist(base);
    res.writeHead(200, {
      'Content-Type': 'audio/x-mpegurl; charset=utf-8',
      'Content-Length': Buffer.byteLength(body),
      'Access-Control-Allow-Origin': '*',
      'Cache-Control': 'no-store',
    });
    return res.end(body);
  }
  if (pathname.startsWith('/hls/')) {
    const name = path.basename(pathname);
    return serveFile(req, res, path.join(MEDIA_DIR, 'hls', name), MIME[path.extname(name)] || 'application/octet-stream');
  }
  if (pathname.startsWith('/catalog/')) return handleCatalog(pathname, base, res);
  if (pathname.startsWith('/meta/')) return handleMeta(pathname, base, res);
  if (pathname.startsWith('/stream/')) return handleStream(pathname, base, res);
  if (pathname.startsWith('/subtitles/')) return handleSubtitles(pathname, base, res);

  if (pathname.startsWith('/media/')) {
    const name = path.basename(pathname);
    return serveMedia(req, res, path.join(MEDIA_DIR, name));
  }
  if (pathname.startsWith('/posters/')) {
    const name = path.basename(pathname);
    return serveFile(req, res, path.join(POSTER_DIR, name), MIME[path.extname(name)] || 'application/octet-stream');
  }
  if (pathname.startsWith('/subs/')) {
    const name = path.basename(pathname);
    return serveFile(req, res, path.join(SUBS_DIR, name), MIME[path.extname(name)] || 'text/plain; charset=utf-8');
  }

  return sendJson(res, { error: 'Not found' }, 404);
});

server.listen(PORT, HOST, () => {
  console.log('');
  console.log('Vela test addon running (dev only — do not ship)');
  console.log(`  Android emulator manifest URL : http://10.0.2.2:${PORT}/manifest.json`);
  console.log(`  This Mac / iOS Simulator URL  : http://127.0.0.1:${PORT}/manifest.json`);
  console.log(`  Android emulator M3U playlist: http://10.0.2.2:${PORT}/playlist.m3u`);
  console.log(`  EPG (auto in playlist header): http://10.0.2.2:${PORT}/epg.xml`);
  console.log(`  Xtream mock: server http://10.0.2.2:${PORT}  username demo  password secret`);
  console.log(`  This Mac M3U playlist        : http://127.0.0.1:${PORT}/playlist.m3u`);
  console.log(`  LAN (physical device)         : http://<this-mac-LAN-ip>:${PORT}/manifest.json`);
  console.log('');
});
