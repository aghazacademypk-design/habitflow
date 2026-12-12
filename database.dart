import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:habitflow/data/models.dart';

/// All queries are scoped by user id so one user can never read or write
/// another user's habits or logs.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'habitflow.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL COLLATE NOCASE UNIQUE,
            salt TEXT NOT NULL,
            hash TEXT NOT NULL,
            created_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE habits(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            name TEXT NOT NULL,
            color INTEGER NOT NULL,
            icon INTEGER NOT NULL,
            goal INTEGER NOT NULL DEFAULT 5,
            paused INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            position INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute('''
          CREATE TABLE logs(
            habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            day TEXT NOT NULL,
            count INTEGER NOT NULL,
            PRIMARY KEY(habit_id, day)
          )''');
        await db.execute('CREATE INDEX idx_habits_user ON habits(user_id)');
        await db.execute('CREATE INDEX idx_logs_user ON logs(user_id)');
      },
    );
  }

  // ------------------------------------------------------------------ users

  Future<Map<String, Object?>?> userRowByName(String name) async {
    final db = await _database;
    final rows = await db.query('users', where: 'name = ?', whereArgs: [name], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<AppUser?> userById(int id) async {
    final db = await _database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<AppUser> createUser(String name, String salt, String hash) async {
    final db = await _database;
    final now = DateTime.now();
    final id = await db.insert('users', {
      'name': name,
      'salt': salt,
      'hash': hash,
      'created_at': now.toIso8601String(),
    });
    return AppUser(id: id, name: name, createdAt: now);
  }

  // ----------------------------------------------------------------- habits

  Future<List<Habit>> habits(int userId) async {
    final db = await _database;
    final rows = await db.query('habits',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'position ASC, id ASC');
    return rows.map(Habit.fromMap).toList();
  }

  Future<int> insertHabit(int userId,
      {required String name,
      required int color,
      required int icon,
      required int goal,
      required int position}) async {
    final db = await _database;
    return db.insert('habits', {
      'user_id': userId,
      'name': name,
      'color': color,
      'icon': icon,
      'goal': goal,
      'paused': 0,
      'created_at': DateTime.now().toIso8601String(),
      'position': position,
    });
  }

  Future<void> updateHabit(Habit h) async {
    final db = await _database;
    await db.update(
      'habits',
      {'name': h.name, 'color': h.color, 'icon': h.icon, 'goal': h.goal, 'paused': h.paused ? 1 : 0},
      where: 'id = ? AND user_id = ?',
      whereArgs: [h.id, h.userId],
    );
  }

  Future<void> deleteHabit(int userId, int habitId) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('logs', where: 'habit_id = ? AND user_id = ?', whereArgs: [habitId, userId]);
      await txn.delete('habits', where: 'id = ? AND user_id = ?', whereArgs: [habitId, userId]);
    });
  }

  // ------------------------------------------------------------------- logs

  Future<Map<int, Map<String, int>>> allLogs(int userId) async {
    final db = await _database;
    final rows = await db.query('logs', where: 'user_id = ?', whereArgs: [userId]);
    final out = <int, Map<String, int>>{};
    for (final r in rows) {
      out.putIfAbsent(r['habit_id'] as int, () => {})[r['day'] as String] = r['count'] as int;
    }
    return out;
  }

  Future<void> setCount(int userId, int habitId, String day, int count) async {
    final db = await _database;
    final own = await db.query('habits',
        columns: ['id'], where: 'id = ? AND user_id = ?', whereArgs: [habitId, userId], limit: 1);
    if (own.isEmpty) throw StateError('Habit does not belong to this user');
    await db.insert(
      'logs',
      {'habit_id': habitId, 'user_id': userId, 'day': day, 'count': count},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Replaces every habit and log of [userId] with [data] (used by restore).
  Future<void> replaceAll(int userId, List<Map<String, Object?>> data) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('logs', where: 'user_id = ?', whereArgs: [userId]);
      await txn.delete('habits', where: 'user_id = ?', whereArgs: [userId]);
      var position = 0;
      for (final h in data) {
        final id = await txn.insert('habits', {
          'user_id': userId,
          'name': h['name'],
          'color': h['color'],
          'icon': h['icon'],
          'goal': h['goal'],
          'paused': (h['paused'] == true) ? 1 : 0,
          'created_at': h['createdAt'],
          'position': position++,
        });
        final batch = txn.batch();
        (h['logs'] as Map<String, int>).forEach((day, count) {
          batch.insert('logs', {'habit_id': id, 'user_id': userId, 'day': day, 'count': count});
        });
        await batch.commit(noResult: true);
      }
    });
  }
}
