import 'asr_interface.dart';
import 'audio_quality.dart';
import 'confidence.dart';
import 'models.dart';
import 'tajweed_rules.dart';
import 'word_diff.dart';

/// Session analyzer — orchestrates the independent layers.
///
/// Honesty contract:
/// * Text layer (diff) runs ONLY on a real transcript with reported
///   confidence. Without ASR it is notAssessed — never guessed.
/// * Rule layer derives EXPECTED rule positions from the text. Judging
///   performance of a rule needs audio evidence; without it every rule
///   position is listed as an expectation, not a finding.
/// * Phoneme/makhraj/sifat layers are notAssessed in Phase 1 (no
///   validated phoneme model yet — see docs/MODEL_EVALUATION.md).
/// * Scores use confirmed findings only.
class RecitationAnalyzer {
  RecitationAnalyzer({
    AsrEngine? asr,
    TajweedRuleEngine? rules,
    WordDiffEngine? diff,
  })  : _asr = asr ?? UnavailableAsrEngine(),
        _rules = rules ?? TajweedRuleEngine(),
        _diff = diff ?? WordDiffEngine();

  final AsrEngine _asr;
  final TajweedRuleEngine _rules;
  final WordDiffEngine _diff;

  /// Expected tajweed rule positions for an ayah (teaching reference).
  List<RulePosition> expectedRules(List<String> ayahWords) =>
      _rules.deriveForAyah(ayahWords);

  /// Full analysis from an already-produced transcript. [transcript]
  /// is null when no ASR ran (normal in Phase 1).
  SessionReport analyze({
    required int surah,
    required int ayahFrom,
    required int ayahTo,
    required SessionMode mode,
    required int durationMs,
    required List<List<String>> expectedAyahWords,
    AsrResult? transcript,
    AudioQuality? audioQuality,
  }) {
    final findings = <RecitationFinding>[];
    final layerStatus = <FindingLayer, ConfidenceLevel>{
      for (final l in FindingLayer.values) l: ConfidenceLevel.notAssessed,
    };

    // Audio quality layer: real metrics when samples were analysed.
    if (audioQuality != null) {
      layerStatus[FindingLayer.audioQuality] =
          audioQuality.verdict == AudioQualityVerdict.good
              ? ConfidenceLevel.confirmed
              : ConfidenceLevel.probable;
      if (audioQuality.verdict == AudioQualityVerdict.unusable) {
        findings.add(
          RecitationFinding(
            layer: FindingLayer.audioQuality,
            type: 'جودة التسجيل',
            surah: surah,
            ayah: ayahFrom,
            word: '',
            expected: 'تسجيل واضح',
            heard: 'تسجيل غير صالح للتحليل',
            confidence: ConfidenceLevel.confirmed,
            reason: audioQuality.reasons.join('؛ '),
          ),
        );
      }
    }

    // Memorization layer: only with a real transcript.
    if (transcript != null) {
      final expected = expectedAyahWords.expand((w) => w).toList();
      final diffs = _diff.diff(expected, transcript.textWords);
      layerStatus[FindingLayer.memorization] = ConfidencePolicy.fromScore(
        transcript.meanConfidence,
      );
      for (final d in diffs) {
        final ayahNo = _ayahOfWord(
          expectedAyahWords,
          d.expectedIndex ?? 0,
          ayahFrom,
        );
        findings.add(
          RecitationFinding(
            layer: FindingLayer.memorization,
            type: switch (d.kind) {
              DiffKind.deletion => 'حذف كلمة',
              DiffKind.addition => 'إضافة كلمة',
              DiffKind.substitution => 'استبدال كلمة',
              DiffKind.reorder => 'تقديم/تأخير كلمة',
              DiffKind.repetition => 'تكرار كلمة',
              DiffKind.correct => 'صحيحة',
            },
            surah: surah,
            ayah: ayahNo,
            word: d.expected ?? d.heard ?? '',
            expected: d.expected ?? '—',
            heard: d.heard ?? '—',
            // A text diff is "confirmed" only if the ASR itself was
            // confident; otherwise it stays a note for human review.
            confidence: ConfidencePolicy.fromScore(transcript.meanConfidence),
            reason: 'مقارنة النص المسمع بالنص القرآني (ثقة التعرف: '
                '${(transcript.meanConfidence * 100).toStringAsFixed(0)}٪)',
          ),
        );
      }
    }

    // Scores: confirmed findings only, per layer.
    final scores = <FindingLayer, double>{};
    for (final layer in FindingLayer.values) {
      final confirmed = findings
          .where(
            (f) =>
                f.layer == layer && f.confidence == ConfidenceLevel.confirmed,
          )
          .length;
      scores[layer] = layerStatus[layer] == ConfidenceLevel.notAssessed
          ? -1 // -1 = not assessed (UI shows "لم يُقيَّم", never a number)
          : (100 - confirmed * 10).clamp(0, 100).toDouble();
    }

    final plan = <String>[];
    if (findings.any((f) => f.confidence == ConfidenceLevel.confirmed)) {
      plan.add('راجع الكلمات المؤكدة الخطأ آيةً آية قبل إعادة التسميع.');
    }
    if (layerStatus[FindingLayer.memorization] == ConfidenceLevel.notAssessed) {
      plan.add(
        'لم تُقيَّم مطابقة الكلمات في هذه الجلسة: نموذج التعرف الصوتي الموثق غير متاح بعد، فلا نخترع نتائج. راجع قواعد التجويد المتوقعة من النص واستمع إلى تسجيلك.',
      );
    }
    if (audioQuality?.verdict == AudioQualityVerdict.unusable) {
      plan.add('أعد التسجيل في مكان هادئ وبمسافة ثابتة من الميكروفون.');
    }

    if (audioQuality != null) {
      scores[FindingLayer.audioQuality] = switch (audioQuality.verdict) {
        AudioQualityVerdict.good => 100,
        AudioQualityVerdict.poor => 60,
        AudioQualityVerdict.unusable => 0,
      };
    }

    return SessionReport(
      surah: surah,
      ayahFrom: ayahFrom,
      ayahTo: ayahTo,
      mode: mode,
      durationMs: durationMs,
      findings: findings,
      layerStatus: layerStatus,
      scores: scores,
      improvementPlan: plan,
    );
  }

  int _ayahOfWord(List<List<String>> ayahs, int wordIndex, int ayahFrom) {
    var seen = 0;
    for (var a = 0; a < ayahs.length; a++) {
      if (wordIndex < seen + ayahs[a].length) return ayahFrom + a;
      seen += ayahs[a].length;
    }
    return ayahFrom;
  }

  bool get asrReady => _asr.isReady;
  String get asrModelId => _asr.modelId;
}
