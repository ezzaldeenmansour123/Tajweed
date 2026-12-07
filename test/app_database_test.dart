import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tajweed/core/db/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late AppDatabase db;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    dir = await Directory.systemTemp.createTemp('tajweed_db_test');
    AppDatabase.testDirectoryOverride = dir.path;
    db = AppDatabase();
    await db.init();
  });

  tearDownAll(() async {
    AppDatabase.testDirectoryOverride = null;
    await dir.delete(recursive: true);
  });

  test('bundled database is complete: 114 surahs worth of ayahs', () async {
    final fatiha = await db.ayahsOfSurah(1);
    expect(fatiha.length, 7);
    final baqarah = await db.ayahsOfSurah(2);
    expect(baqarah.length, 286);
    final nas = await db.ayahsOfSurah(114);
    expect(nas.length, 6);
  });

  test('global ayah number matches the audio CDN numbering', () async {
    expect(await db.globalAyahNumber(1, 1), 1);
    expect(await db.globalAyahNumber(2, 255), 262);
    expect(await db.globalAyahNumber(114, 6), 6236);
  });

  test('search works with and without tashkeel', () async {
    final plain = await db.searchAyahs('اياك نعبد');
    expect(plain.any((r) => r['surah'] == 1 && r['ayah'] == 5), isTrue);
    final vocalized = await db.searchAyahs('إِيَّاكَ نَعْبُدُ');
    expect(vocalized.any((r) => r['surah'] == 1 && r['ayah'] == 5), isTrue);
  });

  test('search survives FTS-hostile input instead of throwing', () async {
    final quoted = await db.searchAyahs('"الله"');
    expect(quoted, isNotEmpty);
    final operators = await db.searchAyahs('الله OR (');
    expect(operators, isA<List>());
    final empty = await db.searchAyahs('   ');
    expect(empty, isEmpty);
  });

  test('bundled muyassar tafsir is present and correct at 2:255', () async {
    final text = await db.tafsirText('muyassar', 2, 255);
    expect(text, isNotNull);
    expect(text, contains('الله الذي لا يستحق الألوهية'));
    final fatiha = await db.tafsirText('muyassar', 1, 1);
    expect(fatiha, isNotNull);
    expect(fatiha!.isNotEmpty, isTrue);
  });

  test('bookmarks toggle without UNIQUE crashes', () async {
    expect(await db.toggleBookmark(2, 255), isTrue);
    expect(await db.isBookmarked(2, 255), isTrue);
    expect(await db.toggleBookmark(2, 255), isFalse);
    expect(await db.isBookmarked(2, 255), isFalse);
    expect(await db.toggleBookmark(2, 255), isTrue);
    final rows = await db.bookmarks();
    expect(rows.length, 1);
  });

  test('reading position round-trips', () async {
    await db.saveReadingPosition(36, 58);
    final pos = await db.readingPosition();
    expect(pos?['surah'], 36);
    expect(pos?['ayah'], 58);
  });

  test('memorization due reviews respect the schedule', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.setMemorized(112, 1,
        status: 'memorized', box: 0, nextReviewMs: now - 1000);
    await db.setMemorized(112, 2,
        status: 'memorized', box: 1, nextReviewMs: now + 86400000);
    final due = await db.dueReviews(now);
    expect(due.any((r) => r['surah'] == 112 && r['ayah'] == 1), isTrue);
    expect(due.any((r) => r['surah'] == 112 && r['ayah'] == 2), isFalse);
    expect(await db.memorizedCount(), greaterThanOrEqualTo(2));
  });

  test('ayah of the day is deterministic for a date', () async {
    final day = DateTime(2026, 12, 7);
    final a = await db.ayahOfDay(day);
    final b = await db.ayahOfDay(day);
    expect(a, isNotNull);
    expect(a?['surah'], b?['surah']);
    expect(a?['ayah'], b?['ayah']);
    expect((a?['text'] as String).length, lessThanOrEqualTo(180));
  });

  test('downloaded tafsir book round-trips through user.db', () async {
    await db.saveDownloadedTafsirBook(
      id: 'testbook',
      title: 'كتاب اختبار',
      author: 'مؤلف اختبار',
      source: 'مصدر اختبار',
      rows: [
        (surah: 1, ayah: 1, text: 'نص تفسير اختباري'),
        (surah: 1, ayah: 2, text: 'نص آخر'),
      ],
    );
    expect(await db.tafsirText('testbook', 1, 1), 'نص تفسير اختباري');
    final books = await db.downloadedTafsirBooks();
    expect(books.any((b) => b['id'] == 'testbook'), isTrue);
    await db.deleteDownloadedTafsirBook('testbook');
    expect(await db.tafsirText('testbook', 1, 1), isNull);
  });

  test('recitation sessions save and count', () async {
    final before = await db.recitationSessionsSince(0);
    await db.saveRecitationSession(
      surah: 1,
      ayahFrom: 1,
      ayahTo: 7,
      mode: 'specificAyahs',
      durationMs: 30000,
      reportJson: '{"findings":[]}',
      audioPath: '/tmp/test.wav',
    );
    expect(await db.recitationSessionsSince(0), before + 1);
    final rows = await db.recitationSessions(limit: 1);
    expect(rows.first['audio_path'], '/tmp/test.wav');
  });

  test('re-init rebuilds a corrupt quran.db but keeps user data', () async {
    await db.toggleBookmark(36, 1);
    // Corrupt the copied quran.db header, then re-init.
    final quranFile = File('${dir.path}/quran.db');
    final bytes = await quranFile.readAsBytes();
    bytes[0] = 0xFF;
    bytes[1] = 0xFF;
    await quranFile.writeAsBytes(bytes, flush: true);
    await db.init();
    final fatiha = await db.ayahsOfSurah(1);
    expect(fatiha.length, 7);
    expect(await db.isBookmarked(36, 1), isTrue,
        reason: 'user.db must survive a quran.db rebuild');
  });
}
