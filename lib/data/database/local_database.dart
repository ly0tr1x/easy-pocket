import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/services/security_service.dart';
import 'seed_data.dart';

/// Local-first database:
/// - On Android / iOS: SQLite with encrypted state envelope.
/// - On Web: SharedPreferences (localStorage) JSON persistence so Web runs identically.
class LocalDatabase {
  static const _dbName = 'easy_pocket.db';
  static const _table = 'secure_store';
  static const _stateKey = 'app_data_v2';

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
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_stateKey);
        if (raw == null || raw.isEmpty) {
          final initial = SeedData.createInitial();
          await save(initial);
          return initial;
        }
        return AppData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }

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
      return SeedData.createInitial();
    }
  }

  Future<void> save(AppData data) async {
    final plainJson = jsonEncode(data.toJson());
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_stateKey, plainJson);
      return;
    }

    final db = await _open();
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
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_stateKey);
      return;
    }
    final db = await _open();
    await db.delete(_table);
  }
}
