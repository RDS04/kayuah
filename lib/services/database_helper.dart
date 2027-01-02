import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/activity.dart';
import 'auth_service.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;
  int activeUserId = 0;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'kayuh.db'),
      version: 7,
      onCreate: (db, version) async {
        await _createActivitiesTable(db);
        await _createMetaTable(db);
        await _createMapTilesTable(db);
        await _createMessagesTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Migrasi aman dari versi lama: tambah kolom baru tanpa menghapus
        // aktivitas lama pengguna.
        if (oldVersion < 2) {
          await _addColumnIfMissing(
            db,
            'stoppedSeconds',
            'INTEGER NOT NULL DEFAULT 0',
          );
          await _addColumnIfMissing(db, 'photoPath', 'TEXT');
          await _addColumnIfMissing(
            db,
            'source',
            "TEXT NOT NULL DEFAULT 'manual'",
          );
          await _createMetaTable(db);
        }
        if (oldVersion < 3) {
          await _addColumnIfMissing(
            db,
            'userId',
            'INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 4) {
          await _createMapTilesTable(db);
        }
        if (oldVersion < 5) {
          await _createMessagesTable(db);
        }
        if (oldVersion < 7) {
          // Bersihkan cache tile OSM/Mapbox lama agar style Mapbox terbaru dimuat ulang.
          await db.delete('map_tiles');
        }
      },
    );
  }

  Future<void> _createActivitiesTable(Database db) async {
    await db.execute('''
      CREATE TABLE activities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL DEFAULT 0,
        title TEXT NOT NULL,
        sportType TEXT NOT NULL,
        startTime TEXT NOT NULL,
        durationSeconds INTEGER NOT NULL,
        distanceMeters REAL NOT NULL,
        avgSpeedKmh REAL NOT NULL,
        maxSpeedKmh REAL NOT NULL,
        elevationGainMeters REAL NOT NULL,
        points TEXT NOT NULL,
        stoppedSeconds INTEGER NOT NULL DEFAULT 0,
        photoPath TEXT,
        source TEXT NOT NULL DEFAULT 'manual'
      )
    ''');
  }

  Future<void> _createMetaTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS kayuh_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createMapTilesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS map_tiles (
        z INTEGER NOT NULL,
        x INTEGER NOT NULL,
        y INTEGER NOT NULL,
        area_id TEXT NOT NULL DEFAULT 'auto',
        bytes BLOB NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (z, x, y)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_map_tiles_area ON map_tiles(area_id)',
    );
  }

  Future<void> _createMessagesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL DEFAULT 0,
        type TEXT NOT NULL DEFAULT 'info',
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        isRead INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _addColumnIfMissing(
    Database db,
    String column,
    String definition,
  ) async {
    final rows = await db.rawQuery('PRAGMA table_info(activities)');
    final exists = rows.any((row) => row['name'] == column);
    if (!exists) {
      await db.execute(
        'ALTER TABLE activities ADD COLUMN $column $definition',
      );
    }
  }

  Future<int> insertActivity(ActivityModel activity) async {
    final db = await database;
    final map = activity.toMap()..['userId'] = activeUserId;
    return db.insert('activities', map);
  }

  Future<void> updateActivity(ActivityModel activity) async {
    if (activity.id == null) return;
    final db = await database;
    final map = activity.toMap()..['userId'] = activeUserId;
    await db.update(
      'activities',
      map,
      where: 'id = ?',
      whereArgs: [activity.id],
    );
  }

  Future<List<ActivityModel>> getAllActivities() async {
    final db = await database;
    final rows = await db.query(
      'activities',
      where: 'userId = ?',
      whereArgs: [activeUserId],
      orderBy: 'startTime DESC',
    );
    return rows.map(ActivityModel.fromMap).toList();
  }

  Future<void> deleteActivity(int id) async {
    final db = await database;
    await db.delete('activities', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> saveMapTile({
    required int z,
    required int x,
    required int y,
    required Uint8List bytes,
    String areaId = 'auto',
  }) async {
    if (kIsWeb) return;
    final db = await database;
    await db.insert(
      'map_tiles',
      {
        'z': z,
        'x': x,
        'y': y,
        'area_id': areaId,
        'bytes': bytes,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Uint8List?> getMapTile(int z, int x, int y) async {
    if (kIsWeb) return null;
    final db = await database;
    final rows = await db.query(
      'map_tiles',
      columns: ['bytes'],
      where: 'z = ? AND x = ? AND y = ?',
      whereArgs: [z, x, y],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['bytes'];
    if (raw is Uint8List) return raw;
    if (raw is List<int>) return Uint8List.fromList(raw);
    return null;
  }

  Future<bool> hasTilesForArea(String areaId) async {
    if (kIsWeb) return false;
    final db = await database;
    final rows = await db.query(
      'map_tiles',
      columns: ['z'],
      where: 'area_id = ?',
      whereArgs: [areaId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> deleteMapTilesForArea(String areaId) async {
    if (kIsWeb) return;
    final db = await database;
    await db.delete('map_tiles', where: 'area_id = ?', whereArgs: [areaId]);
  }

  Future<void> clearAllMapTiles() async {
    if (kIsWeb) return;
    final db = await database;
    await db.delete('map_tiles');
  }

  Future<int> insertMessage({
    required String type,
    required String title,
    required String body,
    bool isRead = false,
    DateTime? createdAt,
  }) async {
    if (kIsWeb) return 0;
    final db = await database;
    return db.insert('messages', {
      'userId': activeUserId,
      'type': type,
      'title': title,
      'body': body,
      'isRead': isRead ? 1 : 0,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getMessages() async {
    if (kIsWeb) return const [];
    final db = await database;
    return db.query(
      'messages',
      where: 'userId = ?',
      whereArgs: [activeUserId],
      orderBy: 'createdAt DESC, id DESC',
      limit: 100,
    );
  }

  Future<void> markAllMessagesRead() async {
    if (kIsWeb) return;
    final db = await database;
    await db.update(
      'messages',
      {'isRead': 1},
      where: 'userId = ? AND isRead = 0',
      whereArgs: [activeUserId],
    );
  }

  Future<void> deleteMessage(int id) async {
    if (kIsWeb) return;
    final db = await database;
    await db.delete(
      'messages',
      where: 'id = ? AND userId = ?',
      whereArgs: [id, activeUserId],
    );
  }

  static Future<List<ActivityModel>>? _activeSync;
  static int? _activeSyncUserId;

  bool _isSameActivity(ActivityModel a, ActivityModel b) {
    if (a.title.trim().toLowerCase() != b.title.trim().toLowerCase()) {
      return false;
    }
    if (a.sportType.trim().toLowerCase() != b.sportType.trim().toLowerCase()) {
      return false;
    }
    if ((a.distanceMeters - b.distanceMeters).abs() > 1.5) return false;
    if ((a.durationSeconds - b.durationSeconds).abs() > 2) return false;
    final dtSec = a.startTime.toUtc().difference(b.startTime.toUtc()).inSeconds.abs();
    // Cocokkan bila selisih waktu <= 120 detik ATAU beda tanggal tidak melebihi 1 hari
    // (mengantisipasi perbedaan zona waktu lokal/UTC antara SQLite dan MySQL).
    if (dtSec <= 120) return true;
    final sameMinuteOfDay =
        a.startTime.hour == b.startTime.hour &&
        a.startTime.minute == b.startTime.minute &&
        (a.startTime.difference(b.startTime).inHours).abs() <= 24;
    if (sameMinuteOfDay) return true;
    final sameCalendarDay = a.startTime.year == b.startTime.year &&
        a.startTime.month == b.startTime.month &&
        a.startTime.day == b.startTime.day &&
        a.distanceMeters > 0;
    return sameCalendarDay && dtSec <= 14 * 3600;
  }

  /// Muat aktivitas lokal sekaligus sinkron dua arah dengan MySQL (`kayuah.activities`).
  /// Otomatis mencegah & membersihkan data duplikat akibat balapan simpan / beda timezone.
  Future<List<ActivityModel>> syncAndLoadActivities({
    required String baseUrl,
    required int userId,
  }) async {
    activeUserId = userId;
    if (_activeSync != null && _activeSyncUserId == userId) {
      return _activeSync!;
    }
    final future = _runSyncAndLoadActivities(baseUrl: baseUrl, userId: userId);
    _activeSync = future;
    _activeSyncUserId = userId;
    try {
      return await future;
    } finally {
      if (identical(_activeSync, future)) {
        _activeSync = null;
        _activeSyncUserId = null;
      }
    }
  }

  Future<List<ActivityModel>> _runSyncAndLoadActivities({
    required String baseUrl,
    required int userId,
  }) async {
    final rawLocal = kIsWeb ? <ActivityModel>[] : await getAllActivities();

    // 1. Bersihkan duplikat yang sudah telanjur tersimpan di SQLite lokal.
    final local = <ActivityModel>[];
    for (final item in rawLocal) {
      final isDup = local.any((kept) => _isSameActivity(kept, item));
      if (isDup) {
        if (!kIsWeb && item.id != null) {
          await deleteActivity(item.id!);
        }
      } else {
        local.add(item);
      }
    }

    if (userId <= 0) return local;

    final rawRemote = await const AuthService().fetchActivities(
      baseUrl: baseUrl,
      userId: userId,
    );

    // 2. Deduplikasi hasil dari server sebelum digabung.
    final remote = <ActivityModel>[];
    for (final r in rawRemote) {
      if (!remote.any((kept) => _isSameActivity(kept, r))) {
        remote.add(r);
      }
    }

    // 3. Unggah aktivitas lokal yang belum ada di server.
    for (final a in local) {
      if (!a.isExample && !remote.any((r) => _isSameActivity(a, r))) {
        try {
          await const AuthService().saveActivity(
            baseUrl: baseUrl,
            userId: userId,
            activity: a,
          );
          remote.add(a);
        } catch (_) {}
      }
    }

    // 4. Unduh aktivitas dari server yang belum ada di lokal.
    final merged = List<ActivityModel>.from(local);
    for (final r in remote) {
      if (!merged.any((m) => _isSameActivity(m, r))) {
        if (!kIsWeb) {
          final id = await insertActivity(r);
          merged.add(r.copyWith(id: id));
        } else {
          merged.add(r);
        }
      }
    }

    merged.sort((a, b) => b.startTime.compareTo(a.startTime));
    return merged;
  }
}
