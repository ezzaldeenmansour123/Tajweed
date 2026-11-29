import '../../../core/db/app_database.dart';

/// Retrieval-only Quranic assistant (Phase 1).
///
/// There is NO language model in the app. Answers come only from the
/// local verified Quran text (FTS search) and are labelled as such.
/// Anything without a local source gets the honest answer:
/// «لا أملك إجابة موثقة». The assistant never invents an ayah, a
/// hadith, a reason of revelation or a ruling, and never claims to be
/// a scholar or mufti.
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
        text: 'اكتب سؤالك، وسأبحث في النص القرآني المحلي.',
        sources: [],
        hasSource: false,
      );
    }
    // Keyword search in the Quran text itself.
    final words = q.split(RegExp(r'\s+')).where((w) => w.length > 2).toList();
    for (final word in words) {
      final hits = await _db.searchAyahs(word, limit: 3);
      if (hits.isNotEmpty) {
        final lines = hits
            .map((h) => 'سورة ${h['surah']} آية ${h['ayah']}: ${h['text']}')
            .join('\n');
        return AssistantAnswer(
          text:
              'وجدت هذه الآيات المتعلقة بكلمة «$word» في المصحف (نص قرآني موثق):\n$lines\n\n'
              'هذا استرجاع نصي فقط — التفسير والشرح يأتيان من مكتبة التفسير بعد تنزيلها والتحقق منها.',
          sources: ['القرآن الكريم — نص عثماني موثق (quran.db)'],
          hasSource: true,
        );
      }
    }
    return AssistantAnswer(
      text:
          'لا أملك إجابة موثقة على هذا السؤال من قاعدة المعرفة المحلية الحالية. '
          'لم أجد آية مطابقة، ومكتبة التفسير لم تُنزَّل بعد. '
          'جرّب صياغة السؤال بكلمة من الآية، أو راجع التفسير بعد اكتمال مكتبته.',
      sources: const [],
      hasSource: false,
    );
  }
}
