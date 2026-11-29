// Pure-Dart runner for the TAJWEED recitation engine (no Flutter).
// Mirrors every case in test/*.dart so the engine logic is EXECUTED here,
// since flutter test cannot run in this environment (no Flutter SDK).
// Run from the project root: dart engine_check.dart
import 'lib/core/utils/arabic_text.dart';
import 'lib/features/recitation/engine/arabic_phonology.dart';
import 'lib/features/recitation/engine/asr_interface.dart';
import 'lib/features/recitation/engine/audio_quality.dart';
import 'lib/features/recitation/engine/confidence.dart';
import 'lib/features/recitation/engine/models.dart';
import 'lib/features/recitation/engine/recitation_analyzer.dart';
import 'lib/features/recitation/engine/tajweed_rules.dart';
import 'lib/features/recitation/engine/word_diff.dart';

var passed = 0;
var failed = 0;
final failures = <String>[];

void check(bool cond, String name) {
  if (cond) {
    passed++;
  } else {
    failed++;
    failures.add(name);
    print('FAIL: $name');
  }
}

void main() {
  final engine = TajweedRuleEngine();
  List<TajweedRuleType> rulesOf(List<String> words) =>
      engine.deriveForAyah(words).map((r) => r.rule).toList();

  // --- tajweed rules ---
  check(
    rulesOf(['مِنْ', 'ءَامَنَ']).contains(TajweedRuleType.izharHalqi),
    'izhar',
  );
  check(
    rulesOf(['مَنْ', 'يَعْمَلْ']).contains(TajweedRuleType.idghamWithGhunna),
    'idgham ghunna',
  );
  check(
    rulesOf(['مِنْ', 'رَبِّهِمْ'])
        .contains(TajweedRuleType.idghamWithoutGhunna),
    'idgham no ghunna',
  );
  check(rulesOf(['مِنْ', 'بَعْدِ']).contains(TajweedRuleType.iqlab), 'iqlab');
  check(
    rulesOf(['مِنْ', 'شَرِّ']).contains(TajweedRuleType.ikhfaHaqiqi),
    'ikhfa',
  );
  check(
    rulesOf(['هُمْ', 'بِالْآخِرَةِ']).contains(TajweedRuleType.ikhfaShafawi),
    'ikhfa shafawi',
  );
  check(
    rulesOf(['لَهُمْ', 'مَا']).contains(TajweedRuleType.idghamShafawi),
    'idgham shafawi',
  );
  check(
    rulesOf(['هُمْ', 'فِيهَا']).contains(TajweedRuleType.izharShafawi),
    'izhar shafawi',
  );
  check(
    rulesOf(['السَّمَاءِ']).contains(TajweedRuleType.maddMuttasil),
    'muttasil',
  );
  check(
    rulesOf(['قَالُوا', 'ءَامَنَّا']).contains(TajweedRuleType.maddMunfasil),
    'munfasil',
  );
  check(rulesOf(['ءَامَنَ']).contains(TajweedRuleType.maddBadal), 'badal');
  check(rulesOf(['الْحَاقَّةُ']).contains(TajweedRuleType.maddLazim), 'lazim');
  final natural = engine
      .deriveForAyah(['قَالَ'])
      .where((r) => r.rule == TajweedRuleType.maddTabiee);
  check(
    natural.isNotEmpty && natural.first.duration == 'حركتان',
    'natural 2 harakah',
  );
  check(rulesOf(['إِنَّ']).contains(TajweedRuleType.ghunna), 'ghunna');
  check(
    rulesOf(['يَقْطَعُونَ']).contains(TajweedRuleType.qalqalahSughra),
    'qalqalah sughra',
  );
  check(rulesOf(['رَبِّ']).contains(TajweedRuleType.tafkhimRaa), 'tafkhim raa');
  check(rulesOf(['رِزْقٍ']).contains(TajweedRuleType.tarqiqRaa), 'tarqiq raa');
  final lazim = engine
      .deriveForAyah(['الْحَاقَّةُ'])
      .firstWhere((r) => r.rule == TajweedRuleType.maddLazim);
  check(lazim.duration == '6 حركات', 'lazim 6');
  final muttasil = engine
      .deriveForAyah(['السَّمَاءِ'])
      .firstWhere((r) => r.rule == TajweedRuleType.maddMuttasil);
  check(muttasil.duration == '4-5 حركات', 'muttasil 4-5');
  // extra: noon sakinah inside one word + tanween at word end
  check(
    rulesOf(['مِنْ', 'ءَامَنَ']).length >= 1,
    'word-end noon uses next word',
  );
  check(
    rulesOf(['كِتَابٌ', 'مُبِينٌ']).contains(TajweedRuleType.ikhfaHaqiqi) ||
        rulesOf(['كِتَابٌ', 'مُبِينٌ'])
            .contains(TajweedRuleType.idghamWithGhunna),
    'tanween at word end uses next word',
  );

  // --- word diff ---
  final diff = WordDiffEngine();
  check(diff.diff(['بسم', 'الله'], ['بسم', 'الله']).isEmpty, 'diff identical');
  final d1 = diff.diff(['بسم', 'الله', 'الرحمن'], ['بسم', 'الرحمن']);
  check(
    d1.length == 1 &&
        d1.first.kind == DiffKind.deletion &&
        d1.first.expected == 'الله',
    'diff deletion',
  );
  final d2 = diff.diff(['بسم', 'الله'], ['بسم', 'الله', 'الرحمن']);
  check(
    d2.length == 1 &&
        d2.first.kind == DiffKind.addition &&
        d2.first.heard == 'الرحمن',
    'diff addition',
  );
  final d3 = diff.diff(['قال', 'الله'], ['قال', 'رب']);
  check(
    d3.length == 1 && d3.first.kind == DiffKind.substitution,
    'diff substitution',
  );
  final d4 = diff.diff(['أ', 'ب', 'ج'], ['ب', 'أ', 'ج']);
  check(
    d4.any((d) => d.kind == DiffKind.reorder) &&
        !d4.any((d) => d.kind == DiffKind.addition),
    'diff reorder',
  );
  final d5 = diff.diff(['الله', 'أكبر'], ['الله', 'الله', 'أكبر']);
  check(d5.any((d) => d.kind == DiffKind.repetition), 'diff repetition');
  check(
    diff.diff(['الْحَمْدُ'], ['الحمد']).isEmpty,
    'diff tashkeel-insensitive',
  );

  // --- confidence ---
  check(
    ConfidencePolicy.fromScore(0.95) == ConfidenceLevel.confirmed,
    'conf 0.95',
  );
  check(
    ConfidencePolicy.fromScore(0.90) == ConfidenceLevel.confirmed,
    'conf 0.90',
  );
  check(
    ConfidencePolicy.fromScore(0.89) == ConfidenceLevel.probable,
    'conf 0.89',
  );
  check(
    ConfidencePolicy.fromScore(0.70) == ConfidenceLevel.probable,
    'conf 0.70',
  );
  check(
    ConfidencePolicy.fromScore(0.50) == ConfidenceLevel.needsHumanReview,
    'conf 0.50',
  );
  check(
    ConfidencePolicy.fromScore(0.20) == ConfidenceLevel.notAssessed,
    'conf 0.20',
  );
  check(
    ConfidencePolicy.fromScore(null) == ConfidenceLevel.notAssessed,
    'conf null',
  );
  check(
    (ConfidencePolicy.combine([0.9, 0.9]) - 0.99).abs() < 0.001,
    'combine 0.9+0.9',
  );
  check(ConfidencePolicy.combine([]) == 0.0, 'combine empty');
  check(ConfidenceLevel.confirmed.scoreWeight == 1.0, 'weight confirmed');
  check(ConfidenceLevel.probable.scoreWeight == 0.0, 'weight probable');

  // --- arabic text ---
  check(ArabicText.stripDiacritics('الْحَمْدُ') == 'الحمد', 'strip tashkeel');
  check(ArabicText.normalize('أحمد') == 'احمد', 'normalize alef');
  check(ArabicText.normalize('ٱللَّه') == 'الله', 'normalize dagger alef');
  check(ArabicText.sameWord('الْحَمْدُ', 'الحمد'), 'sameWord');
  check(!ArabicText.sameWord('الله', 'رب'), 'sameWord false');
  check(ArabicText.words('بسم الله الرحمن').length == 3, 'words split');

  // --- audio quality ---
  final aq = AudioQualityAnalyzer();
  final q1 = aq.analyze(List.filled(16000, 0), 1000);
  check(
    q1.verdict == AudioQualityVerdict.unusable && q1.rms == 0.0,
    'aq silence',
  );
  final q2 = aq.analyze(List.filled(16000, 10000), 1000);
  check(
    q2.verdict == AudioQualityVerdict.good && q2.clippingRatio == 0.0,
    'aq good',
  );
  final q3 = aq.analyze(List.filled(16000, 32767), 1000);
  check(
    q3.verdict != AudioQualityVerdict.good &&
        q3.reasons.any((r) => r.contains('تشبع')),
    'aq clipped',
  );
  final q4 = aq.analyze([], 0);
  check(q4.verdict == AudioQualityVerdict.unusable, 'aq empty');

  // --- analyzer ---
  final analyzer = RecitationAnalyzer();
  final r1 = analyzer.analyze(
    surah: 1,
    ayahFrom: 1,
    ayahTo: 2,
    mode: SessionMode.specificAyahs,
    durationMs: 5000,
    expectedAyahWords: const [],
    transcript: null,
  );
  check(
    r1.layerStatus[FindingLayer.memorization] == ConfidenceLevel.notAssessed,
    'analyzer no-transcript layer',
  );
  check(
    r1.scores[FindingLayer.memorization] == -1,
    'analyzer no-transcript score -1',
  );
  check(
    r1.findings.isEmpty && r1.confirmedErrors == 0,
    'analyzer no-transcript findings',
  );
  final transcript = AsrResult(
    modelId: 'test',
    meanConfidence: 0.95,
    words: const [
      AsrWord(text: 'الْحَمْدُ', startMs: 0, endMs: 500, confidence: 0.95),
      AsrWord(text: 'لِلَّهِ', startMs: 500, endMs: 900, confidence: 0.95),
      AsrWord(
        text: 'الْعَالَمِينَ',
        startMs: 900,
        endMs: 1500,
        confidence: 0.95,
      ),
    ],
  );
  final r2 = analyzer.analyze(
    surah: 1,
    ayahFrom: 2,
    ayahTo: 3,
    mode: SessionMode.specificAyahs,
    durationMs: 2000,
    expectedAyahWords: const [
      ['الْحَمْدُ', 'لِلَّهِ'],
      ['رَبِّ', 'الْعَالَمِينَ'],
    ],
    transcript: transcript,
  );
  check(r2.confirmedErrors == 1, 'analyzer deletion confirmed');
  check(r2.findings.first.type == 'حذف كلمة', 'analyzer deletion type');
  check(r2.findings.first.expected == 'رَبِّ', 'analyzer deletion word');
  final lowTranscript = AsrResult(
    modelId: 'test',
    meanConfidence: 0.55,
    words: const [
      AsrWord(text: 'الْحَمْدُ', startMs: 0, endMs: 500, confidence: 0.55),
    ],
  );
  final r3 = analyzer.analyze(
    surah: 1,
    ayahFrom: 2,
    ayahTo: 2,
    mode: SessionMode.specificAyahs,
    durationMs: 1000,
    expectedAyahWords: const [
      ['الْحَمْدُ', 'لِلَّهِ'],
    ],
    transcript: lowTranscript,
  );
  check(r3.confirmedErrors == 0, 'analyzer low-confidence never confirmed');
  final rules = analyzer.expectedRules(['مِنْ', 'شَرِّ']);
  check(
    rules.any((r) => r.rule == TajweedRuleType.ikhfaHaqiqi),
    'analyzer expected rules',
  );
  check(
    !analyzer.asrReady && analyzer.asrModelId == 'none',
    'asr unavailable by default',
  );

  // --- phonology reference data sanity ---
  check(kLetterPhonology.length == 28, 'phonology 28 letters');
  check(phonologyOf('ق')?.makhraj == Makhraj.tongue, 'phonology qaaf');
  check(
    phonologyOf('ب')?.sifat.contains('قلقلة') ?? false,
    'phonology qalqalah',
  );

  print('---');
  print('PASSED: $passed  FAILED: $failed');
  if (failures.isNotEmpty) {
    print('Failures: ${failures.join(', ')}');
    throw StateError('${failures.length} checks failed');
  }
  print('ALL ENGINE CHECKS PASSED (executed with Dart SDK, no Flutter)');
}
