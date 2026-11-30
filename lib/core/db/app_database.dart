import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Offline database (SQLite + FTS5), schema v1.
///
/// The full Quran text is NOT in the repo: CI builds assets/quran.db with
/// tools/build_db.py (verified 114 surahs / 6236 ayahs) and the app copies
/// it to the app documents directory on first run. If the bundled DB is
/// missing or fails verification, the reader shows a real error state —
/// it never invents ayah text.
///
/// SINGLETON (bug fix, v0.2.1): every screen in the app creates its own
/// `AppDatabase()` — Mushaf, Search, Assistant, Settings, Favorites —
/// and none of them calls init(). Before this fix, only main()'s instance
/// was ever initialized, so every other screen's `.db` getter threw
/// StateError ("قاعدة البيانات غير مهيأة بعد") and the Mushaf tab always
/// showed an error. The factory below makes every `AppDatabase()` return
/// the one instance main() initialized, so all screens share it.
class AppDatabase {
  static AppDatabase? _instance;
  factory AppDatabase() => _instance ??= AppDatabase._internal();
  AppDatabase._internal();

  static const schemaVersion = 1;
  static const bundledAsset = 'assets/quran.db';

  Database? _db;

  Future<void> init() async {
    // Idempotent: a retry (or a second init call) closes any previous
    // connection first instead of leaking a second one.
    await _db?.close();
    _db = null;
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'quran.db');
    if (!await File(path).exists()) {
      await _copyBundled(path);
    }
    _db = await openDatabase(path, readOnly: false);
    try {
      await _verify();
    } catch (_) {
      // BUG FIX (v0.2.0 launch hang): a corrupt or stale copied DB made
      // _verify() throw, main() died before runApp, and the app hung on a
      // blank screen forever. Rebuild the copy once from the bundle.
      await _db?.close();
      _db = null;
      await File(path).delete();
      await _copyBundled(path);
      _db = await openDatabase(path, readOnly: false);
      await _verify(); // throws again only if the bundle itself is bad
    }
    await _ensureUserTables();
  }

  Future<void> _copyBundled(String path) async {
    final bytes = await rootBundle.load(bundledAsset);
    await File(path).writeAsBytes(bytes.buffer.asUint8List(), flush: true);
  }

  Future<void> _verify() async {
    final db = _db!;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM ayahs'),
    );
    if (count != 6236) {
      throw StateError('قاعدة المصحف غير مكتملة: $count آية بدل 6236');
    }
  }

  /// User-data tables live in the same file but are created by the app
  /// (not by build_db.py) so a future text rebuild never wipes them.
  Future<void> _ensureUserTables() async {
    final db = _db!;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookmarks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        surah INTEGER NOT NULL, ayah INTEGER NOT NULL, note TEXT DEFAULT '',
        created_at INTEGER NOT NULL, UNIQUE(surah, ayah))''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reading_position (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        surah INTEGER NOT NULL, ayah INTEGER NOT NULL,
        updated_at INTEGER NOT NULL)''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS memorized (
        surah INTEGER NOT NULL, ayah INTEGER NOT NULL,
        status TEXT NOT NULL, next_review INTEGER,
        updated_at INTEGER NOT NULL, PRIMARY KEY (surah, ayah))''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS wird_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        surah INTEGER NOT NULL, ayah INTEGER NOT NULL,
        shown_at INTEGER NOT NULL)''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recitation_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        surah INTEGER NOT NULL, ayah_from INTEGER NOT NULL,
        ayah_to INTEGER NOT NULL, mode TEXT NOT NULL,
        duration_ms INTEGER NOT NULL, report_json TEXT NOT NULL,
        created_at INTEGER NOT NULL)''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS downloads (
        id TEXT PRIMARY KEY, kind TEXT NOT NULL, label TEXT NOT NULL,
        url TEXT NOT NULL, size_bytes INTEGER, sha256 TEXT,
        status TEXT NOT NULL, downloaded_bytes INTEGER NOT NULL DEFAULT 0,
        path TEXT, updated_at INTEGER NOT NULL)''');
  }

  Database get db {
    final d = _db;
    if (d == null) throw StateError('قاعدة البيانات غير مهيأة بعد');
    return d;
  }

  Future<List<Map<String, Object?>>> ayahsOfSurah(int surah) => db.query(
    'ayahs',
    where: 'surah = ?',
    whereArgs: [surah],
    orderBy: 'ayah',
  );

  Future<Map<String, Object?>?> ayah(int surah, int ayah) async {
    final rows = await db.query(
      'ayahs',
      where: 'surah = ? AND ayah = ?',
      whereArgs: [surah, ayah],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> searchAyahs(
    String query, {
    int limit = 50,
  }) async {
    final plain = query.trim();
    if (plain.isEmpty) return [];
    return db.rawQuery(
      "SELECT a.surah, a.ayah, a.text FROM ayahs a "
      "JOIN ayahs_fts f ON f.rowid = a.rowid "
      "WHERE ayahs_fts MATCH ? LIMIT ?",
      ['"$plain"', limit],
    );
  }

  Future<void> saveReadingPosition(int surah, int ayah) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert('reading_position', {
      'id': 1,
      'surah': surah,
      'ayah': ayah,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, Object?>?> readingPosition() async {
    final rows = await db.query('reading_position', limit: 1);
    return rows.isEmpty ? null : rows.first;
  }
}
