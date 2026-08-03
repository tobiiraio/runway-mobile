import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class PendingSession {
  final int? id;
  final String trackId;
  final int minutes;
  final String date;

  const PendingSession({this.id, required this.trackId, required this.minutes, required this.date});

  Map<String, dynamic> toMap() => {'trackId': trackId, 'minutes': minutes, 'date': date};

  factory PendingSession.fromMap(Map<String, dynamic> m) => PendingSession(
    id: m['id'] as int?,
    trackId: m['trackId'] as String,
    minutes: m['minutes'] as int,
    date: m['date'] as String,
  );
}

class OfflineQueue {
  static Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'offline_queue.db');
    return openDatabase(path, version: 1, onCreate: (db, _) {
      db.execute('''
        CREATE TABLE pending_sessions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          trackId TEXT NOT NULL,
          minutes INTEGER NOT NULL,
          date TEXT NOT NULL
        )
      ''');
    });
  }

  Future<void> enqueue(PendingSession session) async {
    await (await db).insert('pending_sessions', session.toMap());
  }

  Future<List<PendingSession>> getAll() async {
    final rows = await (await db).query('pending_sessions');
    return rows.map(PendingSession.fromMap).toList();
  }

  Future<void> remove(int id) async {
    await (await db).delete('pending_sessions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAll() async {
    await (await db).delete('pending_sessions');
  }
}
