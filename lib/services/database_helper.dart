import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/activity.dart';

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
      version: 3,
      onCreate: (db, version) async {
        await _createActivitiesTable(db);
        await _createMetaTable(db);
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
}
