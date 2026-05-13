import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/activity_log.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('carbon_footprint.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future _createDB(Database db, int version) async {
    await _createNormalizedSchema(db);
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 4) {
      await _createNormalizedSchema(db);
      await _migrateLegacyLogs(db);
      await db.execute('DROP TABLE IF EXISTS logs');
    }
  }

  Future<void> insertLog(ActivityLog log) async {
    final db = await instance.database;

    switch (log.type) {
      case ActivityType.smartTracking:
        await _insertSession(db, log);
        break;
      case ActivityType.food:
        await _insertActivityLog(db, log);
        await db.insert('food_logs', {
          'log_id': log.id,
          'meal_type': log.mealType,
          'quantity': log.quantity,
        });
        break;
      case ActivityType.electricity:
        await _insertActivityLog(db, log);
        await db.insert('electricity_logs', {
          'log_id': log.id,
          'kwh': log.kwh,
          'daily_kwh': log.dailyKwh,
        });
        break;
      case ActivityType.travel:
        await _insertActivityLog(db, log);
        await db.insert('manual_travel_logs', {
          'log_id': log.id,
          'distance': log.distance,
          'transport_type': log.transportType,
          'speed': log.speed,
        });
        break;
    }
  }

  Future<List<ActivityLog>> getAllLogs() async {
    final db = await instance.database;
    final activityLogs = await _fetchActivityLogs(db);
    final sessions = await _fetchSessions(db);
    final allLogs = [...activityLogs, ...sessions];
    allLogs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return allLogs;
  }

  Future<List<ActivityLog>> getLogsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await instance.database;
    final activityLogs = await _fetchActivityLogs(db, start: start, end: end);
    final sessions = await _fetchSessions(db, start: start, end: end);
    final allLogs = [...activityLogs, ...sessions];
    allLogs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return allLogs;
  }

  Future<void> deleteLog(String id) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete(
        'session_points',
        where: 'session_id = ?',
        whereArgs: [id],
      );
      await txn.delete('sessions', where: 'id = ?', whereArgs: [id]);
      await txn.delete('food_logs', where: 'log_id = ?', whereArgs: [id]);
      await txn.delete(
        'electricity_logs',
        where: 'log_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'manual_travel_logs',
        where: 'log_id = ?',
        whereArgs: [id],
      );
      await txn.delete('activity_logs', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> _createNormalizedSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sessions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        vehicle_type TEXT,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        total_distance REAL,
        total_steps INTEGER,
        avg_speed REAL,
        co2 REAL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS session_points (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS activity_logs (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        co2 REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS food_logs (
        log_id TEXT PRIMARY KEY,
        meal_type TEXT,
        quantity REAL,
        FOREIGN KEY (log_id) REFERENCES activity_logs(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS electricity_logs (
        log_id TEXT PRIMARY KEY,
        kwh REAL,
        daily_kwh REAL,
        FOREIGN KEY (log_id) REFERENCES activity_logs(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS manual_travel_logs (
        log_id TEXT PRIMARY KEY,
        distance REAL,
        transport_type TEXT,
        speed REAL,
        FOREIGN KEY (log_id) REFERENCES activity_logs(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _insertActivityLog(Database db, ActivityLog log) async {
    await db.insert('activity_logs', {
      'id': log.id,
      'type': log.type.name,
      'timestamp': log.timestamp.toIso8601String(),
      'co2': log.co2,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _insertSession(Database db, ActivityLog log) async {
    final sessionId = log.sessionId ?? log.id;
    final startTime = log.startTime ?? log.timestamp;
    final endTime = log.endTime ?? log.timestamp;
    final sessionType = (log.sessionType ?? 'walking').toLowerCase();
    final vehicleType = log.vehicleType;

    await db.transaction((txn) async {
      await txn.insert('sessions', {
        'id': sessionId,
        'type': sessionType,
        'vehicle_type': vehicleType,
        'start_time': startTime.toIso8601String(),
        'end_time': endTime.toIso8601String(),
        'total_distance': log.distance,
        'total_steps': log.steps,
        'avg_speed': log.avgSpeed,
        'co2': log.co2,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await txn.delete(
        'session_points',
        where: 'session_id = ?',
        whereArgs: [sessionId],
      );
      for (final point in log.path ?? const <TrackingPathPoint>[]) {
        await txn.insert('session_points', {
          'session_id': sessionId,
          'latitude': point.lat,
          'longitude': point.lng,
          'timestamp': DateTime.fromMillisecondsSinceEpoch(
            point.t * 1000,
          ).toIso8601String(),
        });
      }
    });
  }

  Future<List<ActivityLog>> _fetchActivityLogs(
    Database db, {
    DateTime? start,
    DateTime? end,
  }) async {
    final whereClauses = <String>[];
    final whereArgs = <String>[];
    if (start != null && end != null) {
      whereClauses.add('timestamp BETWEEN ? AND ?');
      whereArgs.add(start.toIso8601String());
      whereArgs.add(end.toIso8601String());
    }

    final rows = await db.query(
      'activity_logs',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'timestamp DESC',
    );

    final result = <ActivityLog>[];
    for (final row in rows) {
      final type = ActivityType.values.firstWhere((e) => e.name == row['type']);
      Map<String, dynamic>? subtypeRow;
      switch (type) {
        case ActivityType.food:
          subtypeRow = await _singleRow(
            db,
            'food_logs',
            'log_id',
            row['id'] as String,
          );
          break;
        case ActivityType.electricity:
          subtypeRow = await _singleRow(
            db,
            'electricity_logs',
            'log_id',
            row['id'] as String,
          );
          break;
        case ActivityType.travel:
          subtypeRow = await _singleRow(
            db,
            'manual_travel_logs',
            'log_id',
            row['id'] as String,
          );
          break;
        case ActivityType.smartTracking:
          break;
      }

      result.add(
        ActivityLog(
          id: row['id'] as String,
          type: type,
          timestamp: DateTime.parse(row['timestamp'] as String),
          co2: (row['co2'] as num).toDouble(),
          mealType: subtypeRow?['meal_type'] as String?,
          quantity: (subtypeRow?['quantity'] as num?)?.toDouble(),
          distance: (subtypeRow?['distance'] as num?)?.toDouble(),
          transportType: subtypeRow?['transport_type'] as String?,
          speed: (subtypeRow?['speed'] as num?)?.toDouble(),
          kwh: (subtypeRow?['kwh'] as num?)?.toDouble(),
          dailyKwh: (subtypeRow?['daily_kwh'] as num?)?.toDouble(),
        ),
      );
    }

    return result;
  }

  Future<List<ActivityLog>> _fetchSessions(
    Database db, {
    DateTime? start,
    DateTime? end,
  }) async {
    final whereClauses = <String>[];
    final whereArgs = <String>[];
    if (start != null && end != null) {
      whereClauses.add('end_time BETWEEN ? AND ?');
      whereArgs.add(start.toIso8601String());
      whereArgs.add(end.toIso8601String());
    }

    final sessionRows = await db.query(
      'sessions',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'end_time DESC',
    );

    if (sessionRows.isEmpty) {
      return [];
    }

    final sessionIds = sessionRows.map((row) => row['id'] as String).toList();
    final pointsRows = await db.query(
      'session_points',
      where: 'session_id IN (${List.filled(sessionIds.length, '?').join(',')})',
      whereArgs: sessionIds,
      orderBy: 'timestamp ASC',
    );

    final pointsBySession = <String, List<TrackingPathPoint>>{};
    for (final row in pointsRows) {
      final sessionId = row['session_id'] as String;
      pointsBySession.putIfAbsent(sessionId, () => <TrackingPathPoint>[]);
      pointsBySession[sessionId]!.add(
        TrackingPathPoint(
          lat: (row['latitude'] as num).toDouble(),
          lng: (row['longitude'] as num).toDouble(),
          t:
              DateTime.parse(
                row['timestamp'] as String,
              ).millisecondsSinceEpoch ~/
              1000,
        ),
      );
    }

    return sessionRows.map((row) {
      final sessionType = (row['type'] as String).toLowerCase();
      return ActivityLog(
        id: row['id'] as String,
        type: ActivityType.smartTracking,
        timestamp: DateTime.parse(row['end_time'] as String),
        co2: (row['co2'] as num?)?.toDouble() ?? 0,
        sessionId: row['id'] as String,
        sessionType: sessionType,
        vehicleType: row['vehicle_type'] as String?,
        startTime: DateTime.parse(row['start_time'] as String),
        endTime: DateTime.parse(row['end_time'] as String),
        path: pointsBySession[row['id'] as String],
        distance: (row['total_distance'] as num?)?.toDouble(),
        steps: row['total_steps'] as int?,
        avgSpeed: (row['avg_speed'] as num?)?.toDouble(),
      );
    }).toList();
  }

  Future<Map<String, dynamic>?> _singleRow(
    Database db,
    String table,
    String column,
    String value,
  ) async {
    final rows = await db.query(
      table,
      where: '$column = ?',
      whereArgs: [value],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> _migrateLegacyLogs(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='logs'",
    );
    if (tables.isEmpty) {
      return;
    }

    final rows = await db.query('logs', orderBy: 'timestamp ASC');
    for (final row in rows) {
      final typeName = row['type'] as String;
      final type = ActivityType.values.firstWhere(
        (value) => value.name == typeName,
      );
      final legacyLog = ActivityLog.fromMap(row);

      switch (type) {
        case ActivityType.smartTracking:
          final sessionId = legacyLog.sessionId ?? legacyLog.id;
          await db.insert('sessions', {
            'id': sessionId,
            'type': (legacyLog.sessionType ?? 'walking').toLowerCase(),
            'vehicle_type': legacyLog.vehicleType,
            'start_time': (legacyLog.startTime ?? legacyLog.timestamp)
                .toIso8601String(),
            'end_time': (legacyLog.endTime ?? legacyLog.timestamp)
                .toIso8601String(),
            'total_distance': legacyLog.distance,
            'total_steps': legacyLog.steps,
            'avg_speed': legacyLog.avgSpeed,
            'co2': legacyLog.co2,
          }, conflictAlgorithm: ConflictAlgorithm.replace);

          for (final point in legacyLog.path ?? const <TrackingPathPoint>[]) {
            await db.insert('session_points', {
              'session_id': sessionId,
              'latitude': point.lat,
              'longitude': point.lng,
              'timestamp': DateTime.fromMillisecondsSinceEpoch(
                point.t * 1000,
              ).toIso8601String(),
            });
          }
          break;
        case ActivityType.food:
          await _insertActivityLog(db, legacyLog);
          await db.insert('food_logs', {
            'log_id': legacyLog.id,
            'meal_type': legacyLog.mealType,
            'quantity': legacyLog.quantity,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case ActivityType.electricity:
          await _insertActivityLog(db, legacyLog);
          await db.insert('electricity_logs', {
            'log_id': legacyLog.id,
            'kwh': legacyLog.kwh,
            'daily_kwh': legacyLog.dailyKwh,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case ActivityType.travel:
          await _insertActivityLog(db, legacyLog);
          await db.insert('manual_travel_logs', {
            'log_id': legacyLog.id,
            'distance': legacyLog.distance,
            'transport_type': legacyLog.transportType,
            'speed': legacyLog.speed,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
          break;
      }
    }
  }
}
