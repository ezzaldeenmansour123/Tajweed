import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/db/app_database.dart';

/// Tafsir library.
///
/// التفسير الميسر is bundled offline in quran.db (built and verified
/// by tools/build_db.py from the AlQuranCloud ar.muyassar edition —
/// King Fahd Quran Complex publication). الجلالين and القرطبي are
/// downloadable from the same verified source into user.db. ابن كثير
/// and الطبري are not on the verified source yet and stay honestly
/// unavailable — no tafsir text is ever invented or misattributed.
class TafsirBook {
  const TafsirBook({
    required this.id,
    required this.title,
    required this.author,
    required this.source,
    this.edition,
    this.bundled = false,
  });
  final String id;
  final String title;
  final String author;
  final String source;

  /// AlQuranCloud edition id for downloadable books.
  final String? edition;
  final bool bundled;

  bool get downloadable => edition != null && !bundled;
}

const List<TafsirBook> kTafsirBooks = [
  TafsirBook(
    id: 'muyassar',
    title: 'التفسير الميسر',
    author: 'مجمع الملك فهد لطباعة المصحف الشريف',
    source: 'AlQuranCloud — طبعة ar.muyassar (مضمّن في التطبيق)',
    bundled: true,
  ),
  TafsirBook(
    id: 'jalalayn',
    title: 'تفسير الجلالين',
    author: 'جلال الدين المحلي وجلال الدين السيوطي',
    source: 'AlQuranCloud — طبعة ar.jalalayn',
    edition: 'ar.jalalayn',
  ),
  TafsirBook(
    id: 'qurtubi',
    title: 'تفسير القرطبي',
    author: 'الإمام القرطبي',
    source: 'AlQuranCloud — طبعة ar.qurtubi',
    edition: 'ar.qurtubi',
  ),
  TafsirBook(
    id: 'ibn_kathir',
    title: 'تفسير ابن كثير',
    author: 'ابن كثير',
    source: 'غير متاح من المصدر الموثق بعد',
  ),
  TafsirBook(
    id: 'tabari',
    title: 'تفسير الطبري',
    author: 'الطبري',
    source: 'غير متاح من المصدر الموثق بعد',
  ),
];

class TafsirRepository {
  TafsirRepository({AppDatabase? db, http.Client? client})
      : _db = db ?? AppDatabase(),
        _client = client ?? http.Client();

  final AppDatabase _db;
  final http.Client _client;

  Future<bool> isDownloaded(String bookId) async {
    final rows = await _db.downloadedTafsirBooks();
    return rows.any((r) => r['id'] == bookId);
  }

  Future<String?> textFor(String bookId, int surah, int ayah) =>
      _db.tafsirText(bookId, surah, ayah);

  /// Downloads a tafsir book from AlQuranCloud, verifies it (edition
  /// id, 114 surahs, 6236 ayahs, no empty texts), and stores it in
  /// user.db. Returns the ayah count stored. Throws with a readable
  /// message on any verification failure — partial data is never kept.
  Future<int> downloadBook(
    TafsirBook book, {
    void Function(double fraction)? onProgress,
  }) async {
    final edition = book.edition;
    if (edition == null) {
      throw StateError('هذا التفسير غير متاح من المصدر الموثق بعد');
    }
    final uri = Uri.parse('https://api.alquran.cloud/v1/quran/$edition');
    final resp = await _client.get(uri);
    if (resp.statusCode != 200) {
      throw StateError('فشل تنزيل التفسير (HTTP ${resp.statusCode})');
    }
    onProgress?.call(0.5);
    final data =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    if (data['code'] != 200) {
      throw StateError('رد المصدر غير صالح (code ${data['code']})');
    }
    final payload = data['data'] as Map<String, dynamic>;
    final editionId =
        (payload['edition'] as Map<String, dynamic>)['identifier'];
    if (editionId != edition) {
      throw StateError('طبعة غير متوقعة من المصدر: $editionId');
    }
    final surahs = payload['surahs'] as List;
    if (surahs.length != 114) {
      throw StateError('عدد السور في التنزيل ${surahs.length} بدل 114');
    }
    final rows = <({int surah, int ayah, String text})>[];
    for (final s in surahs) {
      final surah = s as Map<String, dynamic>;
      final n = surah['number'] as int;
      for (final a in surah['ayahs'] as List) {
        final ayah = a as Map<String, dynamic>;
        final text = (ayah['text'] as String).trim();
        if (text.isEmpty) {
          throw StateError('نص تفسير فارغ عند $n:${ayah['numberInSurah']}');
        }
        rows.add((
          surah: n,
          ayah: ayah['numberInSurah'] as int,
          text: text,
        ));
      }
    }
    if (rows.length != 6236) {
      throw StateError('عدد آيات التفسير ${rows.length} بدل 6236');
    }
    onProgress?.call(0.9);
    await _db.saveDownloadedTafsirBook(
      id: book.id,
      title: book.title,
      author: book.author,
      source: book.source,
      rows: rows,
    );
    onProgress?.call(1);
    return rows.length;
  }
}
