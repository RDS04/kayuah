const http = require('http');
const crypto = require('crypto');
const mysql = require('mysql2/promise');

const PORT = Number(process.env.PORT || 3000);
const DB_CONFIG = {
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '12345678',
  database: process.env.DB_NAME || 'kayuah',
};

let pool;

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
  console.log(`Terhubung ke MySQL database '${DB_CONFIG.database}'.`);
}

function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const derived = crypto.scryptSync(password, salt, 64).toString('hex');
  return `${salt}:${derived}`;
}

function verifyPassword(password, storedHash) {
  const [salt, keyHex] = String(storedHash).split(':');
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
      const [result] = await pool.query(
        'INSERT INTO users (name, email, password_hash) VALUES (?, ?, ?)',
        [name, email, passwordHash]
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
        'SELECT id, name, email, password_hash FROM users WHERE email = ? LIMIT 1',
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
      const startTime = new Date(body.startTime || Date.now());
      const [result] = await pool.query(
        `INSERT INTO activities (
          user_id, title, sport_type, start_time, duration_seconds,
          distance_meters, avg_speed_kmh, max_speed_kmh,
          elevation_gain_meters, stopped_seconds, source, points_json
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          userId,
          String(body.title || 'Aktivitas'),
          String(body.sportType || 'Sepeda'),
          startTime,
          Number(body.durationSeconds || 0),
          Number(body.distanceMeters || 0),
          Number(body.avgSpeedKmh || 0),
          Number(body.maxSpeedKmh || 0),
          Number(body.elevationGainMeters || 0),
          Number(body.stoppedSeconds || 0),
          String(body.source || 'manual'),
          String(body.pointsJson || '[]'),
        ]
      );
      return sendJson(res, 201, { ok: true, id: result.insertId });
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
