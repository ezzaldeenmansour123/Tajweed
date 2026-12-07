/// Shared models for the new TAJWEED recitation engine.
///
/// Design rule (owner requirement): every judgement carries its own
/// confidence, and doubt is NEVER converted into an error. Only
/// [ConfidenceLevel.confirmed] findings count as errors in scores.
enum ConfidenceLevel {
  /// Strong audio + textual evidence.
  confirmed,

  /// Evidence points one way but is not strong enough to call an error.
  probable,

  /// Cannot be decided from this recording — needs a human teacher.
  needsHumanReview,

  /// This layer could not be evaluated (e.g. no ASR model loaded).
  notAssessed,
}

extension ConfidenceLevelX on ConfidenceLevel {
  String get labelAr => switch (this) {
        ConfidenceLevel.confirmed => 'خطأ مؤكد',
        ConfidenceLevel.probable => 'ملاحظة تحتاج مراجعة',
        ConfidenceLevel.needsHumanReview => 'يحتاج مراجعة بشرية',
        ConfidenceLevel.notAssessed => 'لم يُقيَّم',
      };

  /// Score weight: only confirmed findings reduce a score.
  double get scoreWeight => switch (this) {
        ConfidenceLevel.confirmed => 1.0,
        ConfidenceLevel.probable => 0.0,
        ConfidenceLevel.needsHumanReview => 0.0,
        ConfidenceLevel.notAssessed => 0.0,
      };
}

enum FindingLayer {
  memorization,
  pronunciation,
  tashkeel,
  makhraj,
  sifat,
  tajweed,
  madd,
  ghunna,
  waqf,
  audioQuality,
}

extension FindingLayerX on FindingLayer {
  String get labelAr => switch (this) {
        FindingLayer.memorization => 'الحفظ',
        FindingLayer.pronunciation => 'النطق',
        FindingLayer.tashkeel => 'التشكيل',
        FindingLayer.makhraj => 'المخارج',
        FindingLayer.sifat => 'الصفات',
        FindingLayer.tajweed => 'أحكام التجويد',
        FindingLayer.madd => 'المدود',
        FindingLayer.ghunna => 'الغنة',
        FindingLayer.waqf => 'الوقف والابتداء',
        FindingLayer.audioQuality => 'جودة التسجيل',
      };
}

enum DiffKind { deletion, addition, substitution, reorder, repetition, correct }

class WordDiff {
  const WordDiff({
    required this.kind,
    this.expected,
    this.heard,
    this.expectedIndex,
    this.heardIndex,
  });
  final DiffKind kind;
  final String? expected;
  final String? heard;
  final int? expectedIndex;
  final int? heardIndex;
}

class RecitationFinding {
  const RecitationFinding({
    required this.layer,
    required this.type,
    required this.surah,
    required this.ayah,
    required this.word,
    required this.expected,
    required this.heard,
    required this.confidence,
    required this.reason,
    this.audioTimestampMs,
  });
  final FindingLayer layer;
  final String type; // e.g. 'حذف كلمة', 'إخفاء', 'مد متصل'
  final int surah;
  final int ayah;
  final String word;
  final String expected;
  final String heard;
  final ConfidenceLevel confidence;
  final String reason;
  final int? audioTimestampMs;
}

enum SessionMode {
  specificAyahs,
  fullSurah,
  fromMemory,
  withText,
  randomTest,
  reviewMistakes,
  repeated,
  advanced,
}

extension SessionModeX on SessionMode {
  String get labelAr => switch (this) {
        SessionMode.specificAyahs => 'تسميع آيات محددة',
        SessionMode.fullSurah => 'تسميع سورة كاملة',
        SessionMode.fromMemory => 'تسميع من الحفظ دون إظهار النص',
        SessionMode.withText => 'التسميع مع عرض النص',
        SessionMode.randomTest => 'اختبار عشوائي من المحفوظ',
        SessionMode.reviewMistakes => 'مراجعة الأخطاء السابقة',
        SessionMode.repeated => 'التسميع المتكرر',
        SessionMode.advanced => 'اختبار متقدم للحفظ والتجويد',
      };
}

class SessionReport {
  const SessionReport({
    required this.surah,
    required this.ayahFrom,
    required this.ayahTo,
    required this.mode,
    required this.durationMs,
    required this.findings,
    required this.layerStatus,
    required this.scores,
    required this.improvementPlan,
  });
  final int surah;
  final int ayahFrom;
  final int ayahTo;
  final SessionMode mode;
  final int durationMs;
  final List<RecitationFinding> findings;

  /// Per-layer evaluation status: what was actually assessed.
  final Map<FindingLayer, ConfidenceLevel> layerStatus;

  /// 0..100 per layer, computed ONLY from confirmed findings.
  final Map<FindingLayer, double> scores;
  final List<String> improvementPlan;

  int get confirmedErrors =>
      findings.where((f) => f.confidence == ConfidenceLevel.confirmed).length;
  int get probableNotes =>
      findings.where((f) => f.confidence == ConfidenceLevel.probable).length;
  int get unassessedLayers =>
      layerStatus.values.where((c) => c == ConfidenceLevel.notAssessed).length;
}
