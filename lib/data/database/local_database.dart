import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/services/security_service.dart';
import 'seed_data.dart';

/// Local-first SQLite store containing AES-256 encrypted application state.
/// Zero external servers, zero user accounts required.
class LocalDatabase {
  static const _dbName = 'easy_pocket.db';
  static const _table = 'secure_store';
  static const _stateKey = 'app_data_v1';

  Database? _db;
  final SecurityService _security;

  LocalDatabase({SecurityService? security})
      : _security = security ?? SecurityService();

  Future<Database> _open() async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final path = p.join(dbDir, _dbName);
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_table (
            key TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<AppData> load() async {
    try {
      final db = await _open();
      final rows = await db.query(
        _table,
        where: 'key = ?',
        whereArgs: [_stateKey],
        limit: 1,
      );
      if (rows.isEmpty) {
        final initial = SeedData.createInitial();
        await save(initial);
        return initial;
      }
      final envelope = rows.first['payload'] as String;
      final plainJson = await _security.decryptLocalJson(envelope);
      return AppData.fromJson(jsonDecode(plainJson) as Map<String, dynamic>);
    } catch (_) {
      // Fallback safely if secure key changed on device restore.
      return SeedData.createInitial();
    }
  }

  Future<void> save(AppData data) async {
    final db = await _open();
    final plainJson = jsonEncode(data.toJson());
    final envelope = await _security.encryptLocalJson(plainJson);
    await db.insert(
      _table,
      {
        'key': _stateKey,
        'payload': envelope,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearAll() async {
    final db = await _open();
    await db.delete(_table);
  }
}
