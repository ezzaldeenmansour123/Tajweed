import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../utils/arabic_text.dart';

/// Offline databases (SQLite + FTS5), schema v2.
///
/// Two files, deliberately separated (v0.2.4):
/// * `quran.db` — bundled, verified content (Quran text + FTS index +
///   bundled التفسير الميسر). Built by tools/build_db.py in CI and
///   copied from assets on first run. Treated as replaceable: if it is
///   corrupt or from an older schema, it is rebuilt from the bundle.
/// * `user.db` — everything the user creates (bookmarks, reading
///   position, memorization, wird history, recitation sessions,
///   downloads, downloaded tafsir books). NEVER deleted by a Quran-DB
///   rebuild. v0.2.3 kept user tables inside quran.db, so the corrupt-DB
///   self-heal could wipe user data; on first v0.2.4 run any legacy
///   user rows found in quran.db are migrated into user.db first.
///
/// SINGLETON: every screen creates `AppDatabase()` and shares the one
/// instance main() initialized (v0.2.1 fix — keep it).
class AppDatabase {
  static AppDatabase? _instance;
  factory AppDatabase() => _instance ??= AppDatabase._internal();
  AppDatabase._internal();

  static const schemaVersion = 2;
  static const bundledAsset = 'assets/quran.db';
  static const expectedAyahs = 6236;

  Database? _db;
  Database? _userDb;

  /// Directory override for tests (sqflite_common_ffi). Null in the app.
  static String? testDirectoryOverride;

  Future<void> init() async {
    await _db?.close();
    await _userDb?.close();
    _db = null;
    _userDb = null;
    final dir = testDirectoryOverride ??
        (await getApplicationDocumentsDirectory()).path;
    final quranPath = p.join(dir, 'quran.db');
    final userPath = p.join(dir, 'user.db');

    // 1) User DB first (created if absent; never deleted here).
    _userDb = await openDatabase(userPath);
    await _ensureUserTables(_userDb!);

    // 2) Quran DB: copy if absent, then open+verify as one unit. ANY
    // failure (open throws on a corrupt header, verify mismatch, old
    // schema) triggers exactly one rebuild from the bundle. Legacy user
    // rows are migrated BEFORE any delete.
    if (!await File(quranPath).exists()) {
      await _copyBundled(quranPath);
    }
    try {
      _db = await openDatabase(quranPath, readOnly: false);
      await _migrateLegacyUserRows(_db!, _userDb!);
      await _verify();
    } catch (_) {
      await _db?.close();
      _db = null;
      final f = File(quranPath);
      if (await f.exists()) await f.delete();
      await _copyBundled(quranPath);
      _db = await openDatabase(quranPath, readOnly: false);
      await _verify(); // throws again only if the bundle itself is bad
    }
  }

  Future<void> _copyBundled(String path) async {
    final bytes = await rootBundle.load(bundledAsset);
    await File(path).writeAsBytes(bytes.buffer.asUint8List(), flush: true);
  }

  Future<void> _verify() async {
    final db = _db!;
    final integrityRows = await db.rawQuery('PRAGMA integrity_check');
    final integrity = integrityRows.isEmpty
        ? null
        : integrityRows.first.values.first as String?;
    if (integrity != 'ok') {
      throw StateError('فحص سلامة قاعدة المصحف فشل: $integrity');
    }
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM ayahs'),
    );
    if (count != expectedAyahs) {
      throw StateError(
          'قاعدة المصحف غير مكتملة: $count آية بدل $expectedAyahs');
    }
    final ftsCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM ayahs_fts'),
    );
    if (ftsCount != expectedAyahs) {
      throw StateError('فهرس البحث غير مكتمل: $ftsCount بدل $expectedAyahs');
    }
    final versionRows = await db.query(
      'meta',
      where: 'key = ?',
      whereArgs: ['schema_version'],
      limit: 1,
    );
    final version = versionRows.isEmpty
        ? null
        : int.tryParse(versionRows.first['value'] as String? ?? '');
    if (version == null || version < schemaVersion) {
      throw StateError('إصدار قاعدة المصحف قديم ($version) — يُعاد بناؤها');
    }
  }

  /// v0.2.3 stored user tables inside quran.db. Copy any such rows into
  /// user.db (once — INSERT OR IGNORE on natural keys) so upgrading
  /// never loses bookmarks/memorization/sessions.
  Future<void> _migrateLegacyUserRows(Database quran, Database user) async {
    final tables = await quran.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'",
    );
    final names = tables.map((r) => r['name'] as String).toSet();
    const legacy = [
      'bookmarks',
      'reading_position',
      'memorized',
      'wird_history',
      'recitation_sessions',
      'downloads',
    ];
    for (final table in legacy) {
      if (!names.contains(table)) continue;
      final rows = await quran.query(table);
      for (final row in rows) {
        final copy = Map<String, Object?>.from(row);
        if (table == 'bookmarks' ||
            table == 'wird_history' ||
            table == 'recitation_sessions') {
          copy.remove('id'); // let user.db assign fresh ids
        }
        await user.insert(
          table,
          copy,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
  }

  Future<void> _ensureUserTables(Database db) async {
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
        status TEXT NOT NULL, box INTEGER NOT NULL DEFAULT 0,
        next_review INTEGER, updated_at INTEGER NOT NULL,
        PRIMARY KEY (surah, ayah))''');
    // box column may be missing on a user.db created by an earlier build.
    final cols = await db.rawQuery('PRAGMA table_info(memorized)');
    if (!cols.any((c) => c['name'] == 'box')) {
      await db.execute(
        'ALTER TABLE memorized ADD COLUMN box INTEGER NOT NULL DEFAULT 0',
      );
    }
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
        audio_path TEXT, created_at INTEGER NOT NULL)''');
    final scols = await db.rawQuery('PRAGMA table_info(recitation_sessions)');
    if (!scols.any((c) => c['name'] == 'audio_path')) {
      await db.execute(
        'ALTER TABLE recitation_sessions ADD COLUMN audio_path TEXT',
      );
    }
    await db.execute('''
      CREATE TABLE IF NOT EXISTS downloads (
        id TEXT PRIMARY KEY, kind TEXT NOT NULL, label TEXT NOT NULL,
        url TEXT NOT NULL, size_bytes INTEGER, sha256 TEXT,
        status TEXT NOT NULL, downloaded_bytes INTEGER NOT NULL DEFAULT 0,
        path TEXT, updated_at INTEGER NOT NULL)''');
    // Downloaded (non-bundled) tafsir books live here so a Quran-DB
    // rebuild never deletes them.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tafsir_books (
        id TEXT PRIMARY KEY, title TEXT NOT NULL, author TEXT NOT NULL,
        source TEXT NOT NULL, downloaded_at INTEGER NOT NULL)''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tafsir (
        book_id TEXT NOT NULL, surah INTEGER NOT NULL, ayah INTEGER NOT NULL,
        text TEXT NOT NULL,
        PRIMARY KEY (book_id, surah, ayah))''');
  }

  Database get db {
    final d = _db;
    if (d == null) throw StateError('قاعدة البيانات غير مهيأة بعد');
    return d;
  }

  Database get userDb {
    final d = _userDb;
    if (d == null) throw StateError('قاعدة بيانات المستخدم غير مهيأة بعد');
    return d;
  }

  bool get isReady => _db != null && _userDb != null;

  // --- Quran content ---------------------------------------------------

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

  /// Ayah text by surah/ayah, or null when out of range.
  Future<String?> ayahText(int surah, int ayah) async {
    final row = await this.ayah(surah, ayah);
    return row?['text'] as String?;
  }

  /// Global ayah number (1..6236) for audio URLs.
  Future<int?> globalAyahNumber(int surah, int ayah) async {
    final v = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM ayahs WHERE surah < ? OR (surah = ? AND ayah <= ?)',
        [surah, surah, ayah],
      ),
    );
    return v;
  }

  /// FTS5 phrase search over the normalized index. The query is
  /// normalized exactly like the index (ArabicText.normalize) and
  /// FTS operators/quotes in user input are neutralized, so typing
  /// with or without tashkeel — or with a stray quote — searches
  /// instead of throwing a MATCH syntax error.
  Future<List<Map<String, Object?>>> searchAyahs(
    String query, {
    int limit = 50,
  }) async {
    final normalized = ArabicText.normalize(query);
    if (normalized.isEmpty) return [];
    final phrase = '"${normalized.replaceAll('"', '""')}"';
    try {
      return await db.rawQuery(
        'SELECT a.surah, a.ayah, a.text FROM ayahs a '
        'JOIN ayahs_fts f ON f.rowid = a.rowid '
        'WHERE ayahs_fts MATCH ? LIMIT ?',
        [phrase, limit],
      );
    } catch (_) {
      // Fall back to a plain substring search on the normalized column
      // so search never dead-ends on an FTS quirk.
      return db.query(
        'ayahs',
        columns: ['surah', 'ayah', 'text'],
        where: 'text_plain LIKE ?',
        whereArgs: ['%$normalized%'],
        limit: limit,
      );
    }
  }

  // --- Tafsir ------------------------------------------------------------

  Future<List<Map<String, Object?>>> bundledTafsirBooks() =>
      db.query('tafsir_books', orderBy: 'title');

  Future<List<Map<String, Object?>>> downloadedTafsirBooks() =>
      userDb.query('tafsir_books', orderBy: 'title');

  Future<String?> tafsirText(String bookId, int surah, int ayah) async {
    final bundled = await db.query(
      'tafsir',
      columns: ['text'],
      where: 'book_id = ? AND surah = ? AND ayah = ?',
      whereArgs: [bookId, surah, ayah],
      limit: 1,
    );
    if (bundled.isNotEmpty) return bundled.first['text'] as String;
    final downloaded = await userDb.query(
      'tafsir',
      columns: ['text'],
      where: 'book_id = ? AND surah = ? AND ayah = ?',
      whereArgs: [bookId, surah, ayah],
      limit: 1,
    );
    return downloaded.isEmpty ? null : downloaded.first['text'] as String;
  }

  Future<void> saveDownloadedTafsirBook({
    required String id,
    required String title,
    required String author,
    required String source,
    required List<({int surah, int ayah, String text})> rows,
  }) async {
    await userDb.transaction((txn) async {
      await txn.insert(
          'tafsir_books',
          {
            'id': id,
            'title': title,
            'author': author,
            'source': source,
            'downloaded_at': DateTime.now().millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.delete('tafsir', where: 'book_id = ?', whereArgs: [id]);
      final batch = txn.batch();
      for (final r in rows) {
        batch.insert('tafsir', {
          'book_id': id,
          'surah': r.surah,
          'ayah': r.ayah,
          'text': r.text,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> deleteDownloadedTafsirBook(String id) async {
    await userDb.transaction((txn) async {
      await txn.delete('tafsir', where: 'book_id = ?', whereArgs: [id]);
      await txn.delete('tafsir_books', where: 'id = ?', whereArgs: [id]);
    });
  }

  // --- Reading position & bookmarks --------------------------------------

  Future<void> saveReadingPosition(int surah, int ayah) async {
    await userDb.insert(
        'reading_position',
        {
          'id': 1,
          'surah': surah,
          'ayah': ayah,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, Object?>?> readingPosition() async {
    final rows = await userDb.query('reading_position', limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<bool> isBookmarked(int surah, int ayah) async {
    final rows = await userDb.query(
      'bookmarks',
      where: 'surah = ? AND ayah = ?',
      whereArgs: [surah, ayah],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Returns true when the ayah is bookmarked after the toggle.
  Future<bool> toggleBookmark(int surah, int ayah) async {
    if (await isBookmarked(surah, ayah)) {
      await userDb.delete(
        'bookmarks',
        where: 'surah = ? AND ayah = ?',
        whereArgs: [surah, ayah],
      );
      return false;
    }
    await userDb.insert(
        'bookmarks',
        {
          'surah': surah,
          'ayah': ayah,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore);
    return true;
  }

  Future<List<Map<String, Object?>>> bookmarks() =>
      userDb.query('bookmarks', orderBy: 'created_at DESC');

  Future<void> deleteBookmark(int id) =>
      userDb.delete('bookmarks', where: 'id = ?', whereArgs: [id]);

  // --- Memorization -------------------------------------------------------

  Future<Map<String, Object?>?> memorizedRow(int surah, int ayah) async {
    final rows = await userDb.query(
      'memorized',
      where: 'surah = ? AND ayah = ?',
      whereArgs: [surah, ayah],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> setMemorized(
    int surah,
    int ayah, {
    required String status,
    required int box,
    required int? nextReviewMs,
  }) async {
    await userDb.insert(
        'memorized',
        {
          'surah': surah,
          'ayah': ayah,
          'status': status,
          'box': box,
          'next_review': nextReviewMs,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> removeMemorized(int surah, int ayah) => userDb.delete(
        'memorized',
        where: 'surah = ? AND ayah = ?',
        whereArgs: [surah, ayah],
      );

  Future<int> memorizedCount() async =>
      Sqflite.firstIntValue(
        await userDb.rawQuery('SELECT COUNT(*) FROM memorized'),
      ) ??
      0;

  Future<List<Map<String, Object?>>> dueReviews(int nowMs) => userDb.query(
        'memorized',
        where: 'next_review IS NOT NULL AND next_review <= ?',
        whereArgs: [nowMs],
        orderBy: 'next_review ASC',
      );

  Future<List<Map<String, Object?>>> allMemorized() =>
      userDb.query('memorized', orderBy: 'surah, ayah');

  Future<List<Map<String, Object?>>> memorizedSince(int sinceMs) =>
      userDb.query(
        'memorized',
        where: 'updated_at >= ?',
        whereArgs: [sinceMs],
        orderBy: 'updated_at DESC',
      );

  // --- Wird ----------------------------------------------------------------

  Future<void> recordWirdShown(int surah, int ayah) async {
    await userDb.insert('wird_history', {
      'surah': surah,
      'ayah': ayah,
      'shown_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<Map<String, Object?>>> wirdHistory({int limit = 30}) =>
      userDb.query('wird_history', orderBy: 'shown_at DESC', limit: limit);

  /// Deterministic ayah of the day: seeded by the local date so every
  /// reminder on the same day shows the same ayah, rotating through
  /// the whole Quran over time. Short ayahs only (<= 180 chars) so the
  /// notification body stays readable.
  Future<Map<String, Object?>?> ayahOfDay(DateTime day) async {
    final seed = day.year * 372 + day.month * 31 + day.day;
    final rows = await db.rawQuery(
      'SELECT surah, ayah, text FROM ayahs WHERE LENGTH(text) <= 180 '
      'ORDER BY (rowid * 2654435761 + ?) % 4294967296 LIMIT 1',
      [seed],
    );
    return rows.isEmpty ? null : rows.first;
  }

  // --- Recitation sessions ---------------------------------------------------

  Future<int> saveRecitationSession({
    required int surah,
    required int ayahFrom,
    required int ayahTo,
    required String mode,
    required int durationMs,
    required String reportJson,
    String? audioPath,
  }) async {
    return userDb.insert('recitation_sessions', {
      'surah': surah,
      'ayah_from': ayahFrom,
      'ayah_to': ayahTo,
      'mode': mode,
      'duration_ms': durationMs,
      'report_json': reportJson,
      'audio_path': audioPath,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<Map<String, Object?>>> recitationSessions({int limit = 20}) =>
      userDb.query('recitation_sessions',
          orderBy: 'created_at DESC', limit: limit);

  Future<int> recitationSessionsSince(int sinceMs) async =>
      Sqflite.firstIntValue(
        await userDb.rawQuery(
          'SELECT COUNT(*) FROM recitation_sessions WHERE created_at >= ?',
          [sinceMs],
        ),
      ) ??
      0;

  // --- Downloads -------------------------------------------------------------

  Future<void> upsertDownload(Map<String, Object?> row) async {
    await userDb.insert(
      'downloads',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> downloadRow(String id) async {
    final rows = await userDb.query(
      'downloads',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> downloads() =>
      userDb.query('downloads', orderBy: 'updated_at DESC');

  Future<void> deleteDownload(String id) =>
      userDb.delete('downloads', where: 'id = ?', whereArgs: [id]);
}
