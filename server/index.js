const fs = require('fs');
const path = require('path');
const http = require('http');
const crypto = require('crypto');
const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');

const envPath = path.join(__dirname, '.env');
if (fs.existsSync(envPath)) {
  for (const line of fs.readFileSync(envPath, 'utf8').split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('#')) continue;
    const eq = trimmed.indexOf('=');
    if (eq > 0) {
      const key = trimmed.slice(0, eq).trim();
      const val = trimmed.slice(eq + 1).trim();
      if (!process.env[key]) process.env[key] = val;
    }
  }
}

const PORT = Number(process.env.PORT || 3000);
const GOOGLE_CLIENT_ID =
  process.env.GOOGLE_CLIENT_ID ||
  '682451196065-t1ekire881ubg3k449g7lc0pnjd4eopp.apps.googleusercontent.com';
const GOOGLE_CLIENT_SECRET = process.env.GOOGLE_CLIENT_SECRET || '';
const pendingGoogleAuth = new Map();
const DB_CONFIG = {
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '12345678',
  database: process.env.DB_NAME || 'kayuah',
};

let pool;
let passwordColumn = 'password_hash';
let hasRoleColumn = false;
let hasTimestampColumns = false;

async function exchangeGoogleCodeAndUpsert(code, redirectUri) {
  const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      code,
      client_id: GOOGLE_CLIENT_ID,
      client_secret: GOOGLE_CLIENT_SECRET,
      redirect_uri: redirectUri,
      grant_type: 'authorization_code',
    }),
  });
  const tokenJson = await tokenRes.json();
  if (!tokenRes.ok || !tokenJson.access_token) {
    throw new Error(
      tokenJson.error_description || tokenJson.error || 'Gagal menukar kode Google.'
    );
  }

  const profileRes = await fetch('https://www.googleapis.com/oauth2/v3/userinfo', {
    headers: { Authorization: `Bearer ${tokenJson.access_token}` },
  });
  const profile = await profileRes.json();
  const email = String(profile.email || '').trim().toLowerCase();
  const name = String(profile.name || email.split('@')[0] || 'Pengguna Google').trim();
  if (!email) {
    throw new Error('Akun Google tidak memiliki alamat email.');
  }

  const [existing] = await pool.query(
    'SELECT id, name, email FROM users WHERE email = ? LIMIT 1',
    [email]
  );
  if (existing.length > 0) {
    const user = existing[0];
    if (!user.name && name) {
      await pool.query('UPDATE users SET name = ? WHERE id = ?', [name, user.id]);
      user.name = name;
    }
    return { id: user.id, name: user.name, email: user.email };
  }

  const now = new Date();
  const cols = ['name', 'email', passwordColumn];
  const vals = [name, email, randomHash];
  if (hasRoleColumn) { cols.push('role'); vals.push('user'); }
  if (hasTimestampColumns) { cols.push('created_at', 'updated_at'); vals.push(now, now); }
  const placeholders = cols.map(() => '?').join(', ');
  const [result] = await pool.query(
    `INSERT INTO users (${cols.join(', ')}) VALUES (${placeholders})`,
    vals
  );
  return { id: result.insertId, name, email };
}

function googleCallbackHtml(ok, message) {
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Kayuh</title></head><body style="font-family:sans-serif;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0;background:#fff7f2;color:#171a17;text-align:center;padding:24px;"><div><h2 style="color:${ok ? '#D94F1E' : '#B3261E'}">${message}</h2><p>Kembali ke aplikasi Kayuh...</p><a href="kayuh://oauth-done" style="display:inline-block;margin-top:12px;padding:12px 24px;background:#D94F1E;color:#fff;border-radius:999px;text-decoration:none;font-weight:bold;">Buka Kayuh</a></div><script>setTimeout(function(){window.location.href='kayuh://oauth-done';},300);</script></body></html>`;
}

async function initDatabase() {
  // Buat database kayuah bila belum ada
  const conn = await mysql.createConnection({
    host: DB_CONFIG.host,
    port: DB_CONFIG.port,
    user: DB_CONFIG.user,
    password: DB_CONFIG.password,
  });
  await conn.query(
    `CREATE DATABASE IF NOT EXISTS \`${DB_CONFIG.database}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`
  );
  await conn.end();

  pool = mysql.createPool({
    ...DB_CONFIG,
    waitForConnections: true,
    connectionLimit: 10,
  });

  await pool.query(`
    CREATE TABLE IF NOT EXISTS users (
      id INT AUTO_INCREMENT PRIMARY KEY,
      name VARCHAR(120) NOT NULL,
      email VARCHAR(180) NOT NULL UNIQUE,
      password_hash VARCHAR(255) NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
  `);
  const [userCols] = await pool.query('SHOW COLUMNS FROM users');
  const colNames = new Set(userCols.map((c) => c.Field));
  if (colNames.has('password') && !colNames.has('password_hash')) {
    passwordColumn = 'password';
  } else {
    passwordColumn = 'password_hash';
  }
  hasRoleColumn = colNames.has('role');
  hasTimestampColumns = colNames.has('created_at') && colNames.has('updated_at');
  await pool.query(`
    CREATE TABLE IF NOT EXISTS activities (
      id INT AUTO_INCREMENT PRIMARY KEY,
      user_id INT NOT NULL,
      title VARCHAR(180) NOT NULL,
      sport_type VARCHAR(40) NOT NULL,
      start_time DATETIME NOT NULL,
      duration_seconds INT NOT NULL DEFAULT 0,
      distance_meters DOUBLE NOT NULL DEFAULT 0,
      avg_speed_kmh DOUBLE NOT NULL DEFAULT 0,
      max_speed_kmh DOUBLE NOT NULL DEFAULT 0,
      elevation_gain_meters DOUBLE NOT NULL DEFAULT 0,
      stopped_seconds INT NOT NULL DEFAULT 0,
      source VARCHAR(40) NOT NULL DEFAULT 'manual',
      points_json LONGTEXT NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      CONSTRAINT fk_activities_user
        FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE CASCADE
    )
  `);
  await pool.query(`
    CREATE TABLE IF NOT EXISTS offline_maps (
      id INT AUTO_INCREMENT PRIMARY KEY,
      user_id BIGINT UNSIGNED NOT NULL,
      area_id VARCHAR(120) NOT NULL,
      name VARCHAR(180) NOT NULL,
      detail VARCHAR(255) NOT NULL,
      size_mb DOUBLE NOT NULL DEFAULT 0,
      downloaded_at DATETIME NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE KEY uq_offline_user_area (user_id, area_id),
      CONSTRAINT fk_offline_maps_user
        FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE CASCADE
    )
  `);
  await pool.query(`
    CREATE TABLE IF NOT EXISTS user_follows (
      id INT AUTO_INCREMENT PRIMARY KEY,
      follower_id BIGINT UNSIGNED NOT NULL,
      following_id BIGINT UNSIGNED NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE KEY uq_user_follow (follower_id, following_id),
      CONSTRAINT fk_follow_follower
        FOREIGN KEY (follower_id) REFERENCES users(id)
        ON DELETE CASCADE,
      CONSTRAINT fk_follow_following
        FOREIGN KEY (following_id) REFERENCES users(id)
        ON DELETE CASCADE
    )
  `);
  await pool.query(`
    CREATE TABLE IF NOT EXISTS user_messages (
      id INT AUTO_INCREMENT PRIMARY KEY,
      user_id BIGINT UNSIGNED NOT NULL,
      type VARCHAR(40) NOT NULL DEFAULT 'info',
      title VARCHAR(180) NOT NULL,
      body TEXT NOT NULL,
      is_read TINYINT(1) NOT NULL DEFAULT 0,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      CONSTRAINT fk_messages_user
        FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE CASCADE
    )
  `);
  await pool.query(`
    CREATE TABLE IF NOT EXISTS web_sso_tokens (
      id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
      user_id BIGINT UNSIGNED NOT NULL,
      token VARCHAR(80) NOT NULL UNIQUE,
      expires_at DATETIME NOT NULL,
      used_at DATETIME NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      CONSTRAINT fk_web_sso_user
        FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE CASCADE
    )
  `);
  console.log(`Terhubung ke MySQL database '${DB_CONFIG.database}'.`);
}

function hashPassword(password) {
  return bcrypt.hashSync(password, 10);
}

function verifyPassword(password, storedHash) {
  const raw = String(storedHash || '');
  if (raw.startsWith('$2a$') || raw.startsWith('$2b$') || raw.startsWith('$2y$')) {
    const normalized = raw.replace(/^\$2y\$/, '$2a$');
    return bcrypt.compareSync(password, normalized);
  }
  const [salt, keyHex] = raw.split(':');
  if (!salt || !keyHex) return false;
  const keyBuf = Buffer.from(keyHex, 'hex');
  const derivedBuf = crypto.scryptSync(password, salt, 64);
  if (keyBuf.length !== derivedBuf.length) return false;
  return crypto.timingSafeEqual(keyBuf, derivedBuf);
}

function sendJson(res, statusCode, payload) {
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  });
  res.end(JSON.stringify(payload));
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 1024 * 1024 * 2) {
        reject(new Error('Body terlalu besar'));
      }
    });
    req.on('end', () => {
      try {
        resolve(raw ? JSON.parse(raw) : {});
      } catch {
        reject(new Error('Format JSON tidak valid'));
      }
    });
    req.on('error', reject);
  });
}

const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') {
    return sendJson(res, 204, {});
  }

  try {
    if (req.method === 'GET' && req.url === '/health') {
      await pool.query('SELECT 1');
      return sendJson(res, 200, { ok: true, database: DB_CONFIG.database });
    }

    if (req.method === 'POST' && req.url === '/api/signup') {
      const body = await readJsonBody(req);
      const name = String(body.name || '').trim();
      const email = String(body.email || '').trim().toLowerCase();
      const password = String(body.password || '');

      if (!name || !email || password.length < 6) {
        return sendJson(res, 400, {
          ok: false,
          message: 'Nama, email, dan password (minimal 6 karakter) wajib diisi.',
        });
      }

      const [existing] = await pool.query(
        'SELECT id FROM users WHERE email = ? LIMIT 1',
        [email]
      );
      if (existing.length > 0) {
        return sendJson(res, 409, {
          ok: false,
          message: 'Email sudah terdaftar. Silakan masuk (Login).',
        });
      }

      const passwordHash = hashPassword(password);
      const now = new Date();
      const cols = ['name', 'email', passwordColumn];
      const vals = [name, email, passwordHash];
      if (hasRoleColumn) { cols.push('role'); vals.push('user'); }
      if (hasTimestampColumns) { cols.push('created_at', 'updated_at'); vals.push(now, now); }
      const placeholders = cols.map(() => '?').join(', ');
      const [result] = await pool.query(
        `INSERT INTO users (${cols.join(', ')}) VALUES (${placeholders})`,
        vals
      );

      return sendJson(res, 201, {
        ok: true,
        user: { id: result.insertId, name, email },
      });
    }

    if (req.method === 'POST' && req.url === '/api/login') {
      const body = await readJsonBody(req);
      const email = String(body.email || '').trim().toLowerCase();
      const password = String(body.password || '');

      if (!email || !password) {
        return sendJson(res, 400, {
          ok: false,
          message: 'Email dan password wajib diisi.',
        });
      }

      const [rows] = await pool.query(
        `SELECT id, name, email, ${passwordColumn} AS password_hash FROM users WHERE email = ? LIMIT 1`,
        [email]
      );
      if (rows.length === 0 || !verifyPassword(password, rows[0].password_hash)) {
        return sendJson(res, 401, {
          ok: false,
          message: 'Email atau password salah.',
        });
      }

      return sendJson(res, 200, {
        ok: true,
        user: {
          id: rows[0].id,
          name: rows[0].name,
          email: rows[0].email,
        },
      });
    }

    const parsedUrl = new URL(req.url, `http://localhost:${PORT}`);

    if (req.method === 'POST' && parsedUrl.pathname === '/api/auth/google/exchange') {
      const body = await readJsonBody(req);
      const code = String(body.code || '').trim();
      const redirectUri = String(
        body.redirectUri || `http://localhost:${PORT}/api/auth/google/callback`
      ).trim();
      if (!code) {
        return sendJson(res, 400, {
          ok: false,
          message: 'Kode otorisasi Google tidak ditemukan.',
        });
      }
      const user = await exchangeGoogleCodeAndUpsert(code, redirectUri);
      return sendJson(res, 200, { ok: true, user });
    }

    if (req.method === 'GET' && parsedUrl.pathname === '/api/auth/google/callback') {
      const code = parsedUrl.searchParams.get('code') || '';
      const state = parsedUrl.searchParams.get('state') || '';
      const errParam = parsedUrl.searchParams.get('error') || '';
      const redirectUri = `http://localhost:${PORT}/api/auth/google/callback`;

      if (errParam || !code) {
        if (state) {
          pendingGoogleAuth.set(state, {
            status: 'error',
            message: errParam || 'Login Google dibatalkan.',
          });
        }
        res.writeHead(400, { 'Content-Type': 'text/html; charset=utf-8' });
        return res.end(googleCallbackHtml(false, 'Login Google dibatalkan.'));
      }

      try {
        const user = await exchangeGoogleCodeAndUpsert(code, redirectUri);
        if (state) {
          pendingGoogleAuth.set(state, { status: 'done', user });
        }
        res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
        return res.end(googleCallbackHtml(true, 'Berhasil masuk dengan Google!'));
      } catch (e) {
        if (state) {
          pendingGoogleAuth.set(state, {
            status: 'error',
            message: e.message || 'Gagal verifikasi akun Google.',
          });
        }
        res.writeHead(500, { 'Content-Type': 'text/html; charset=utf-8' });
        return res.end(googleCallbackHtml(false, 'Gagal memverifikasi akun Google.'));
      }
    }

    if (req.method === 'GET' && parsedUrl.pathname === '/api/auth/google/status') {
      const state = parsedUrl.searchParams.get('state') || '';
      const entry = pendingGoogleAuth.get(state);
      if (!entry) {
        return sendJson(res, 200, { ok: true, status: 'pending' });
      }
      if (entry.status === 'done') {
        pendingGoogleAuth.delete(state);
        return sendJson(res, 200, { ok: true, status: 'done', user: entry.user });
      }
      pendingGoogleAuth.delete(state);
      return sendJson(res, 400, {
        ok: false,
        status: 'error',
        message: entry.message || 'Login Google gagal.',
      });
    }

    if (req.method === 'GET' && parsedUrl.pathname === '/api/activities') {
      const userId = Number(parsedUrl.searchParams.get('userId') || 0);
      if (!userId) {
        return sendJson(res, 400, { ok: false, message: 'userId wajib diisi.' });
      }
      const [rows] = await pool.query(
        'SELECT * FROM activities WHERE user_id = ? ORDER BY start_time DESC',
        [userId]
      );
      return sendJson(res, 200, { ok: true, activities: rows });
    }

    if (req.method === 'POST' && parsedUrl.pathname === '/api/activities') {
      const body = await readJsonBody(req);
      const userId = Number(body.userId || 0);
      if (!userId) {
        return sendJson(res, 400, { ok: false, message: 'userId wajib diisi.' });
      }
      const title = String(body.title || 'Aktivitas').trim() || 'Aktivitas';
      const sportType = String(body.sportType || 'Sepeda').trim() || 'Sepeda';
      const startTime = new Date(body.startTime || Date.now());
      const durationSeconds = Number(body.durationSeconds || 0);
      const distanceMeters = Number(body.distanceMeters || 0);
      const avgSpeedKmh = Number(body.avgSpeedKmh || 0);
      const maxSpeedKmh = Number(body.maxSpeedKmh || 0);
      const elevationGainMeters = Number(body.elevationGainMeters || 0);
      const stoppedSeconds = Number(body.stoppedSeconds || 0);
      const source = String(body.source || 'manual');
      const pointsJson = String(body.pointsJson || '[]');

      const [existing] = await pool.query(
        `SELECT id FROM activities
         WHERE user_id = ? AND title = ?
           AND ABS(TIMESTAMPDIFF(SECOND, start_time, ?)) <= 2
         LIMIT 1`,
        [userId, title, startTime]
      );
      if (existing.length > 0) {
        return sendJson(res, 200, { ok: true, id: existing[0].id, duplicate: true });
      }

      let calories = Math.round(Number(body.calories || 0));
      const modeLower = sportType.toLowerCase();
      if (calories <= 0 && modeLower !== 'motor' && modeLower !== 'mobil' && durationSeconds > 0) {
        const met = modeLower === 'lari' ? 9.8 : modeLower === 'jalan' ? 3.8 : 7.5;
        calories = Math.round(met * 70 * (durationSeconds / 3600));
      }

      let maxElevationM = Math.round(Number(body.maxElevationM || 0));
      if (maxElevationM <= 0) {
        try {
          const pts = JSON.parse(pointsJson);
          if (Array.isArray(pts)) {
            for (const pt of pts) {
              const elev = Number(pt?.elevation || 0);
              if (elev > maxElevationM) maxElevationM = Math.round(elev);
            }
          }
        } catch {}
      }

      const now = new Date();
      const [result] = await pool.query(
        `INSERT INTO activities (
          user_id, title, sport_type, start_time, duration_seconds,
          distance_meters, avg_speed_kmh, max_speed_kmh,
          elevation_gain_meters, stopped_seconds, source, points_json,
          calories, max_elevation_m, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          userId,
          title,
          sportType,
          startTime,
          durationSeconds,
          distanceMeters,
          avgSpeedKmh,
          maxSpeedKmh,
          elevationGainMeters,
          stoppedSeconds,
          source,
          pointsJson,
          calories,
          maxElevationM,
          now,
          now,
        ]
      );

      const kmText = (distanceMeters / 1000).toFixed(2);
      await pool.query(
        'INSERT INTO user_messages (user_id, type, title, body) VALUES (?, ?, ?, ?)',
        [
          userId,
          'activity',
          `Pencapaian ${sportType}: ${title}`,
          `Jarak ${kmText} km dengan kecepatan rata-rata ${avgSpeedKmh.toFixed(1)} km/j.`,
        ]
      );
      return sendJson(res, 201, { ok: true, id: result.insertId });
    }

    if (req.method === 'DELETE' && parsedUrl.pathname === '/api/activities') {
      const userId = Number(parsedUrl.searchParams.get('userId') || 0);
      const title = String(parsedUrl.searchParams.get('title') || '').trim();
      const startTimeRaw = parsedUrl.searchParams.get('startTime') || '';
      if (!userId || !title || !startTimeRaw) {
        return sendJson(res, 400, { ok: false, message: 'userId, title, dan startTime wajib diisi.' });
      }
      const startTime = new Date(startTimeRaw);
      await pool.query(
        `DELETE FROM activities
         WHERE user_id = ? AND title = ?
           AND ABS(TIMESTAMPDIFF(SECOND, start_time, ?)) <= 2`,
        [userId, title, startTime]
      );
      return sendJson(res, 200, { ok: true });
    }

    if (req.method === 'GET' && parsedUrl.pathname === '/api/offline-maps') {
      const userId = Number(parsedUrl.searchParams.get('userId') || 0);
      if (!userId) {
        return sendJson(res, 400, { ok: false, message: 'userId wajib diisi.' });
      }
      const [rows] = await pool.query(
        'SELECT area_id, name, detail, size_mb, downloaded_at FROM offline_maps WHERE user_id = ? ORDER BY downloaded_at DESC',
        [userId]
      );
      return sendJson(res, 200, { ok: true, maps: rows });
    }

    if (req.method === 'POST' && parsedUrl.pathname === '/api/offline-maps') {
      const body = await readJsonBody(req);
      const userId = Number(body.userId || 0);
      const areaId = String(body.areaId || '').trim();
      if (!userId || !areaId) {
        return sendJson(res, 400, { ok: false, message: 'userId dan areaId wajib diisi.' });
      }
      const downloadedAt = new Date(body.downloadedAt || Date.now());
      await pool.query(
        `INSERT INTO offline_maps (user_id, area_id, name, detail, size_mb, downloaded_at)
         VALUES (?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
           name = VALUES(name),
           detail = VALUES(detail),
           size_mb = VALUES(size_mb),
           downloaded_at = VALUES(downloaded_at)`,
        [
          userId,
          areaId,
          String(body.name || 'Area Peta'),
          String(body.detail || ''),
          Number(body.sizeMb || 0),
          downloadedAt,
        ]
      );
      return sendJson(res, 201, { ok: true });
    }

    if (req.method === 'DELETE' && parsedUrl.pathname === '/api/offline-maps') {
      const userId = Number(parsedUrl.searchParams.get('userId') || 0);
      const areaId = String(parsedUrl.searchParams.get('areaId') || '').trim();
      if (!userId || !areaId) {
        return sendJson(res, 400, { ok: false, message: 'userId dan areaId wajib diisi.' });
      }
      await pool.query(
        'DELETE FROM offline_maps WHERE user_id = ? AND area_id = ?',
        [userId, areaId]
      );
      return sendJson(res, 200, { ok: true });
    }

    if (req.method === 'GET' && parsedUrl.pathname === '/api/profile/follows') {
      const userId = Number(parsedUrl.searchParams.get('userId') || 0);
      if (!userId) {
        return sendJson(res, 200, {
          ok: true,
          followingCount: 0,
          followersCount: 0,
          users: [],
        });
      }

      const [[{ cnt: followingCount }]] = await pool.query(
        'SELECT COUNT(*) AS cnt FROM user_follows WHERE follower_id = ?',
        [userId]
      );
      const [[{ cnt: followersCount }]] = await pool.query(
        'SELECT COUNT(*) AS cnt FROM user_follows WHERE following_id = ?',
        [userId]
      );
      const [otherUsers] = await pool.query(
        `SELECT u.id, u.name, u.email,
                (SELECT COUNT(*) FROM user_follows uf1 WHERE uf1.following_id = u.id) AS followers_count,
                (SELECT COUNT(*) FROM user_follows uf2 WHERE uf2.follower_id = u.id) AS following_count,
                (SELECT COUNT(*) FROM activities a WHERE a.user_id = u.id) AS activities_count,
                EXISTS(SELECT 1 FROM user_follows uf3 WHERE uf3.follower_id = ? AND uf3.following_id = u.id) AS is_following
         FROM users u
         WHERE u.id != ?
         ORDER BY activities_count DESC, u.id DESC
         LIMIT 50`,
        [userId, userId]
      );

      const [followersRows] = await pool.query(
        `SELECT u.id, u.name, u.email, uf.created_at AS followed_at
         FROM user_follows uf
         JOIN users u ON u.id = uf.follower_id
         WHERE uf.following_id = ?
         ORDER BY uf.created_at DESC
         LIMIT 30`,
        [userId]
      );

      return sendJson(res, 200, {
        ok: true,
        followingCount: Number(followingCount || 0),
        followersCount: Number(followersCount || 0),
        followers: followersRows.map((f) => ({
          id: Number(f.id),
          name: f.name,
          email: f.email,
          followedAt: f.followed_at ? new Date(f.followed_at).toISOString() : null,
        })),
        users: otherUsers.map((u) => ({
          id: Number(u.id),
          name: u.name,
          email: u.email,
          followersCount: Number(u.followers_count || 0),
          followingCount: Number(u.following_count || 0),
          activitiesCount: Number(u.activities_count || 0),
          isFollowing: Boolean(u.is_following),
        })),
      });
    }

    if (req.method === 'POST' && parsedUrl.pathname === '/api/profile/follow') {
      const body = await readJsonBody(req);
      const followerId = Number(body.followerId || 0);
      const followingId = Number(body.followingId || 0);
      if (!followerId || !followingId || followerId === followingId) {
        return sendJson(res, 400, {
          ok: false,
          message: 'followerId dan followingId tidak valid.',
        });
      }

      const [existing] = await pool.query(
        'SELECT id FROM user_follows WHERE follower_id = ? AND following_id = ? LIMIT 1',
        [followerId, followingId]
      );

      let isFollowing = false;
      if (existing.length > 0) {
        await pool.query('DELETE FROM user_follows WHERE id = ?', [existing[0].id]);
        isFollowing = false;
      } else {
        await pool.query(
          'INSERT INTO user_follows (follower_id, following_id) VALUES (?, ?)',
          [followerId, followingId]
        );
        isFollowing = true;
        const [followerRows] = await pool.query(
          'SELECT name, email FROM users WHERE id = ? LIMIT 1',
          [followerId]
        );
        const followerName = followerRows[0]?.name || 'Pengguna Kayuah';
        const followerEmail = followerRows[0]?.email || '';
        await pool.query(
          'INSERT INTO user_messages (user_id, type, title, body) VALUES (?, ?, ?, ?)',
          [
            followingId,
            'follow',
            `${followerName} mengikuti akunmu`,
            `${followerName}${followerEmail ? ` (${followerEmail})` : ''} mulai mengikuti akun KAYUAH kamu.`,
          ]
        );
      }

      const [[{ cnt: followingCount }]] = await pool.query(
        'SELECT COUNT(*) AS cnt FROM user_follows WHERE follower_id = ?',
        [followerId]
      );
      const [[{ cnt: followersCount }]] = await pool.query(
        'SELECT COUNT(*) AS cnt FROM user_follows WHERE following_id = ?',
        [followingId]
      );

      return sendJson(res, 200, {
        ok: true,
        isFollowing,
        followingCount: Number(followingCount || 0),
        followersCount: Number(followersCount || 0),
      });
    }

    if (req.method === 'GET' && parsedUrl.pathname === '/api/messages') {
      const userId = Number(parsedUrl.searchParams.get('userId') || 0);
      if (!userId) {
        return sendJson(res, 200, { ok: true, unreadCount: 0, messages: [] });
      }
      const [rows] = await pool.query(
        `SELECT id, user_id, type, title, body, is_read, created_at
         FROM user_messages
         WHERE user_id = ?
         ORDER BY created_at DESC, id DESC
         LIMIT 100`,
        [userId]
      );
      const unreadCount = rows.filter((r) => !r.is_read).length;
      return sendJson(res, 200, {
        ok: true,
        unreadCount,
        messages: rows.map((r) => ({
          id: Number(r.id),
          userId: Number(r.user_id),
          type: r.type,
          title: r.title,
          body: r.body,
          isRead: Boolean(r.is_read),
          createdAt: r.created_at ? new Date(r.created_at).toISOString() : null,
        })),
      });
    }

    if (req.method === 'POST' && parsedUrl.pathname === '/api/messages') {
      const body = await readJsonBody(req);
      const userId = Number(body.userId || 0);
      const type = String(body.type || 'info').trim();
      const title = String(body.title || '').trim();
      const msgBody = String(body.body || '').trim();
      if (!userId || !title) {
        return sendJson(res, 400, { ok: false, message: 'userId dan title wajib diisi.' });
      }
      const [result] = await pool.query(
        'INSERT INTO user_messages (user_id, type, title, body) VALUES (?, ?, ?, ?)',
        [userId, type, title, msgBody]
      );
      return sendJson(res, 201, { ok: true, id: result.insertId });
    }

    if (req.method === 'POST' && parsedUrl.pathname === '/api/messages/read') {
      const body = await readJsonBody(req);
      const userId = Number(body.userId || 0);
      if (userId > 0) {
        await pool.query(
          'UPDATE user_messages SET is_read = 1 WHERE user_id = ? AND is_read = 0',
          [userId]
        );
      }
      return sendJson(res, 200, { ok: true });
    }

    if (req.method === 'POST' && parsedUrl.pathname === '/api/web-sso-token') {
      const body = await readJsonBody(req);
      const userId = Number(body.userId || 0);
      if (!userId) {
        return sendJson(res, 400, { ok: false, message: 'userId wajib diisi.' });
      }
      const [users] = await pool.query('SELECT id FROM users WHERE id = ? LIMIT 1', [userId]);
      if (users.length === 0) {
        return sendJson(res, 404, { ok: false, message: 'Akun tidak ditemukan.' });
      }
      const token = crypto.randomBytes(24).toString('hex');
      const expiresAt = new Date(Date.now() + 5 * 60 * 1000);
      await pool.query(
        'INSERT INTO web_sso_tokens (user_id, token, expires_at) VALUES (?, ?, ?)',
        [userId, token, expiresAt]
      );
      return sendJson(res, 201, { ok: true, token });
    }

    return sendJson(res, 404, { ok: false, message: 'Endpoint tidak ditemukan' });
  } catch (err) {
    console.error(err);
    return sendJson(res, 500, {
      ok: false,
      message: 'Terjadi kesalahan pada server MySQL.',
    });
  }
});

async function exchangeGoogleCodeAndUpsert(code, redirectUri) {
  const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      code,
      client_id: GOOGLE_CLIENT_ID,
      client_secret: GOOGLE_CLIENT_SECRET,
      redirect_uri: redirectUri,
      grant_type: 'authorization_code',
    }),
  });
  const tokenJson = await tokenRes.json();
  if (!tokenRes.ok || !tokenJson.access_token) {
    throw new Error(
      tokenJson.error_description || tokenJson.error || 'Gagal menukar kode Google.'
    );
  }

  const profileRes = await fetch('https://www.googleapis.com/oauth2/v3/userinfo', {
    headers: { Authorization: `Bearer ${tokenJson.access_token}` },
  });
  const profile = await profileRes.json();
  const email = String(profile.email || '').trim().toLowerCase();
  const name = String(profile.name || email.split('@')[0] || 'Pengguna Google').trim();
  if (!email) {
    throw new Error('Akun Google tidak memiliki alamat email.');
  }

  const [existing] = await pool.query(
    'SELECT id, name, email FROM users WHERE email = ? LIMIT 1',
    [email]
  );
  if (existing.length > 0) {
    const user = existing[0];
    if (!user.name && name) {
      await pool.query('UPDATE users SET name = ? WHERE id = ?', [name, user.id]);
      user.name = name;
    }
    return { id: user.id, name: user.name, email: user.email };
  }

  const now = new Date();
  const cols = ['name', 'email', passwordColumn];
  const vals = [name, email, randomHash];
  if (hasRoleColumn) { cols.push('role'); vals.push('user'); }
  if (hasTimestampColumns) { cols.push('created_at', 'updated_at'); vals.push(now, now); }
  const placeholders = cols.map(() => '?').join(', ');
  const [result] = await pool.query(
    `INSERT INTO users (${cols.join(', ')}) VALUES (${placeholders})`,
    vals
  );
  return { id: result.insertId, name, email };
}

function googleCallbackHtml(ok, message) {
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Kayuh</title></head><body style="font-family:sans-serif;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0;background:#fff7f2;color:#171a17;text-align:center;padding:24px;"><div><h2 style="color:${ok ? '#D94F1E' : '#B3261E'}">${message}</h2><p>Kembali ke aplikasi Kayuh...</p><a href="kayuh://oauth-done" style="display:inline-block;margin-top:12px;padding:12px 24px;background:#D94F1E;color:#fff;border-radius:999px;text-decoration:none;font-weight:bold;">Buka Kayuh</a></div><script>setTimeout(function(){window.location.href='kayuh://oauth-done';},300);</script></body></html>`;
}

initDatabase()
  .then(() => {
    server.listen(PORT, '0.0.0.0', () => {
      console.log(`Kayuh Auth API berjalan di http://0.0.0.0:${PORT}`);
    });
  })
  .catch((err) => {
    console.error('Gagal terhubung ke MySQL:', err.message);
    process.exit(1);
  });
