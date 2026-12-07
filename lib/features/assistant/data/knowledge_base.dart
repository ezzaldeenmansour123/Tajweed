import '../../../core/db/app_database.dart';

/// Retrieval-only Quranic assistant.
///
/// There is NO language model in the app. Answers come only from the
/// local verified Quran text and the bundled التفسير الميسر
/// (King Fahd Quran Complex), always with citations. Anything without
/// a local source gets the honest answer: «لا أملك إجابة موثقة». The
/// assistant never invents an ayah, a hadith, a reason of revelation
/// or a ruling, and never claims to be a scholar or mufti.
class AssistantAnswer {
  const AssistantAnswer({
    required this.text,
    required this.sources,
    required this.hasSource,
  });
  final String text;
  final List<String> sources;
  final bool hasSource;
}

class KnowledgeBase {
  KnowledgeBase(this._db);
  final AppDatabase _db;

  Future<AssistantAnswer> answer(String question) async {
    final q = question.trim();
    if (q.isEmpty) {
      return const AssistantAnswer(
        text: 'اكتب سؤالك، وسأبحث في النص القرآني والتفسير الميسر.',
        sources: [],
        hasSource: false,
      );
    }
    // Try the whole phrase first, then individual meaningful words.
    final candidates = <String>[
      q,
      ...q.split(RegExp(r'\s+')).where((w) => w.length > 2),
    ];
    for (final candidate in candidates) {
      final hits = await _db.searchAyahs(candidate, limit: 3);
      if (hits.isEmpty) continue;
      final buffer =
          StringBuffer('وجدت هذه الآيات المتعلقة بـ«$candidate» في المصحف:\n');
      final sources = <String>['القرآن الكريم — نص عثماني موثق'];
      for (final h in hits) {
        buffer.writeln('\nسورة ${h['surah']} آية ${h['ayah']}: ${h['text']}');
      }
      // Add the bundled tafsir for the first hit, cited.
      final first = hits.first;
      final tafsir = await _db.tafsirText(
          'muyassar', first['surah'] as int, first['ayah'] as int);
      if (tafsir != null) {
        buffer.writeln('\nتفسير الآية الأولى (التفسير الميسر): $tafsir');
        sources.add('التفسير الميسر — مجمع الملك فهد لطباعة المصحف الشريف');
      }
      buffer.writeln(
          '\nهذا استرجاع نصي موثق من المصحف والتفسير الميسر فقط — لقراءة التفسير كاملاً افتح شاشة التفسير.');
      return AssistantAnswer(
        text: buffer.toString(),
        sources: sources,
        hasSource: true,
      );
    }
    return const AssistantAnswer(
      text: 'لا أملك إجابة موثقة على هذا السؤال من قاعدة المعرفة المحلية. '
          'لم أجد آية مطابقة في المصحف. جرّب صياغة السؤال بكلمة من الآية، '
          'أو ابحث في شاشة البحث القرآني، أو راجع شاشة التفسير.',
      sources: [],
      hasSource: false,
    );
  }
}
