import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/work_record.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) {
      return _db!;
    }
    final root = await getDatabasesPath();
    _db = await openDatabase(
      p.join(root, 'atolye_gunluk.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE records (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          type TEXT NOT NULL, title TEXT NOT NULL, description TEXT NOT NULL,
          location TEXT NOT NULL, created_at TEXT NOT NULL,
          completed_at TEXT, deleted_at TEXT, status TEXT NOT NULL
        )''');
        await db.execute('''CREATE TABLE events (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          record_id INTEGER NOT NULL, event_type TEXT NOT NULL,
          occurred_at TEXT NOT NULL, payload TEXT NOT NULL
        )''');
        await db.execute('''CREATE TABLE daily_snapshots (
          day TEXT PRIMARY KEY, payload TEXT NOT NULL, created_at TEXT NOT NULL
        )''');
        await db.execute('ALTER TABLE records ADD COLUMN photo_path TEXT');
        await db.execute('ALTER TABLE records ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE records ADD COLUMN photo_path TEXT');
          await db.execute('ALTER TABLE records ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0');
        }
      },
    );
    return _db!;
  }

  String dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _event(DatabaseExecutor db, WorkRecord record, String type) async {
    await db.insert('events', {
      'record_id': record.id,
      'event_type': type,
      'occurred_at': DateTime.now().toIso8601String(),
      'payload': jsonEncode(record.toMap()),
    });
  }

  Future<int> add(WorkRecord record) async {
    final db = await database;
    return db.transaction((txn) async {
      final maxRows = await txn.rawQuery('SELECT COALESCE(MAX(sort_order), -1) AS m FROM records WHERE type=? AND status=?', [record.type, record.status]);
      final nextOrder = ((maxRows.first['m'] as int?) ?? -1) + 1;
      final values = record.toMap()..remove('id')..['sort_order'] = nextOrder;
      final id = await txn.insert('records', values);
      final saved = WorkRecord(
        id: id, type: record.type, title: record.title,
        description: record.description, location: record.location,
        createdAt: record.createdAt, photoPath: record.photoPath,
      );
      await _event(txn, saved, 'created');
      return id;
    });
  }

  Future<void> update(WorkRecord record) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('records', record.toMap()..remove('id'), where: 'id=?', whereArgs: [record.id]);
      await _event(txn, record, 'updated');
    });
  }

  Future<void> complete(WorkRecord record) async {
    final done = record.copyWith(status: 'completed', completedAt: DateTime.now(), clearDeletedAt: true);
    await update(done);
    final db = await database;
    await db.transaction((txn) async {
      await _event(txn, done, 'completed');
      await txn.insert('events', {
        'record_id': record.id, 'event_type': 'completed',
        'occurred_at': DateTime.now().toIso8601String(), 'payload': jsonEncode(done.toMap()),
      });
    });
  }

  Future<void> softDelete(WorkRecord record) async {
    final deleted = record.copyWith(status: 'deleted', deletedAt: DateTime.now());
    await update(deleted);
    final db = await database;
    await db.insert('events', {
      'record_id': record.id, 'event_type': 'deleted',
      'occurred_at': DateTime.now().toIso8601String(), 'payload': jsonEncode(deleted.toMap()),
    });
  }

  Future<void> restore(WorkRecord record) async {
    final restored = record.copyWith(status: record.completedAt == null ? 'open' : 'completed', clearDeletedAt: true);
    await update(restored);
    final db = await database;
    await db.insert('events', {
      'record_id': record.id, 'event_type': 'restored',
      'occurred_at': DateTime.now().toIso8601String(), 'payload': jsonEncode(restored.toMap()),
    });
  }

  Future<void> permanentlyDelete(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('events', where: 'record_id=?', whereArgs: [id]);
      await txn.delete('records', where: 'id=?', whereArgs: [id]);
    });
  }

  Future<void> emptyTrash() async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query('records', columns: ['id'], where: "status='deleted'");
      for (final row in rows) {
        final id = row['id'] as int;
        await txn.delete('events', where: 'record_id=?', whereArgs: [id]);
      }
      await txn.delete('records', where: "status='deleted'");
    });
  }

  Future<void> saveOrder(List<WorkRecord> records) async {
    final db = await database;
    await db.transaction((txn) async {
      for (var i = 0; i < records.length; i++) {
        await txn.update('records', {'sort_order': i}, where: 'id=?', whereArgs: [records[i].id]);
      }
    });
  }

  Future<List<WorkRecord>> current({String? type, bool trash = false}) async {
    final db = await database;
    final where = <String>[trash ? "status='deleted'" : "status='open'"];
    final args = <Object?>[];
    if (type != null) { where.add('type=?'); args.add(type); }
    final rows = await db.query('records', where: where.join(' AND '), whereArgs: args, orderBy: 'sort_order ASC, created_at DESC');
    return rows.map(WorkRecord.fromMap).toList();
  }

  // Replays the event stream up to the selected day's end. Future changes cannot alter an earlier report.
  Future<Map<String, List<WorkRecord>>> snapshot(DateTime day, {bool refresh = false}) async {
    final db = await database;
    final key = dayKey(day);
    final cached = await db.query('daily_snapshots', where: 'day=?', whereArgs: [key]);
    final today = dayKey(DateTime.now()) == key;
    if (cached.isNotEmpty && !refresh && !today) {
      final raw = jsonDecode(cached.first['payload'] as String) as Map<String, dynamic>;
      return {
        'fault': (raw['fault'] as List).map((e) => WorkRecord.fromMap(Map<String, Object?>.from(e))).toList(),
        'completed': (raw['completed'] as List).map((e) => WorkRecord.fromMap(Map<String, Object?>.from(e))).toList(),
        'pending': (raw['pending'] as List).map((e) => WorkRecord.fromMap(Map<String, Object?>.from(e))).toList(),
        'notes': (raw['notes'] as List? ?? []).map((e) => WorkRecord.fromMap(Map<String, Object?>.from(e))).toList(),
      };
    }
    final cutoff = DateTime(day.year, day.month, day.day, 23, 59, 59, 999).toIso8601String();
    final rows = await db.query('events', where: 'occurred_at<=?', whereArgs: [cutoff], orderBy: 'occurred_at ASC, id ASC');
    final states = <int, WorkRecord>{};
    for (final row in rows) {
      final payload = jsonDecode(row['payload'] as String) as Map<String, dynamic>;
      final record = WorkRecord.fromMap(Map<String, Object?>.from(payload));
      final id = row['record_id'] as int;
      if (record.deletedAt != null && !record.deletedAt!.isAfter(day)) {
        states.remove(id);
      } else {
        states[id] = record;
      }
    }
    final faults = <WorkRecord>[];
    final completed = <WorkRecord>[];
    final pending = <WorkRecord>[];
    for (final r in states.values) {
      if (r.status == 'completed' && r.completedAt != null && dayKey(r.completedAt!) == key) {
        completed.add(r);
      } else if (r.status == 'open' && (r.completedAt == null || r.completedAt!.isAfter(day))) {
        if (r.type == 'fault') {
          faults.add(r);
        } else {
          pending.add(r);
        }
      }
    }
    final notes = states.values.where((r) => r.type == 'note' && r.status == 'completed' && r.completedAt != null && dayKey(r.completedAt!) == key).toList();
    final result = {'fault': faults, 'completed': completed, 'pending': pending, 'notes': notes};
    final payload = jsonEncode(result.map((k, v) => MapEntry(k, v.map((e) => e.toMap()).toList())));
    await db.insert('daily_snapshots', {'day': key, 'payload': payload, 'created_at': DateTime.now().toIso8601String()}, conflictAlgorithm: ConflictAlgorithm.replace);
    return result;
  }

  Future<List<DateTime>> archiveDays() async {
    final db = await database;
    final rows = await db.query('events', columns: ['occurred_at'], distinct: true, orderBy: 'occurred_at DESC');
    final days = <String>{};
    for (final r in rows) { days.add(dayKey(DateTime.parse(r['occurred_at'] as String))); }
    return days.map((s) => DateTime.parse(s)).toList()..sort((a,b) => b.compareTo(a));
  }
}
