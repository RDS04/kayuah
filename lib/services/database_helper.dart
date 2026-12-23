import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/activity.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'kayuh.db'),
      version: 2,
      onCreate: (db, version) async {
        await _createActivitiesTable(db);
        await _createMetaTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Migrasi aman dari versi 1: tambah kolom baru tanpa menghapus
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
      },
    );
  }

  Future<void> _createActivitiesTable(Database db) async {
    await db.execute('''
      CREATE TABLE activities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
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
    return db.insert('activities', activity.toMap());
  }

  Future<void> updateActivity(ActivityModel activity) async {
    if (activity.id == null) return;
    final db = await database;
    await db.update(
      'activities',
      activity.toMap(),
      where: 'id = ?',
      whereArgs: [activity.id],
    );
  }

  Future<List<ActivityModel>> getAllActivities() async {
    final db = await database;
    final rows = await db.query('activities', orderBy: 'startTime DESC');
    return rows.map(ActivityModel.fromMap).toList();
  }

  Future<void> deleteActivity(int id) async {
    final db = await database;
    await db.delete('activities', where: 'id = ?', whereArgs: [id]);
  }
}
