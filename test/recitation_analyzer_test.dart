import 'package:flutter_test/flutter_test.dart';
import 'package:tajweed/features/recitation/engine/asr_interface.dart';
import 'package:tajweed/features/recitation/engine/models.dart';
import 'package:tajweed/features/recitation/engine/recitation_analyzer.dart';

void main() {
  final analyzer = RecitationAnalyzer();

  test(
    'without a transcript every layer is notAssessed, never a zero score',
    () {
      final report = analyzer.analyze(
        surah: 1,
        ayahFrom: 1,
        ayahTo: 2,
        mode: SessionMode.specificAyahs,
        durationMs: 5000,
        expectedAyahWords: const [],
        transcript: null,
      );
      expect(
        report.layerStatus[FindingLayer.memorization],
        ConfidenceLevel.notAssessed,
      );
      expect(report.scores[FindingLayer.memorization], -1);
      expect(report.findings, isEmpty);
      expect(report.confirmedErrors, 0);
    },
  );

  test(
    'a confident transcript with a deletion yields one confirmed finding',
    () {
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
      final report = analyzer.analyze(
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
      expect(report.confirmedErrors, 1);
      expect(report.findings.first.type, 'حذف كلمة');
      expect(report.findings.first.expected, 'رَبِّ');
      expect(report.findings.first.confidence, ConfidenceLevel.confirmed);
    },
  );

  test('a low-confidence transcript never produces confirmed errors', () {
    final transcript = AsrResult(
      modelId: 'test',
      meanConfidence: 0.55,
      words: const [
        AsrWord(text: 'الْحَمْدُ', startMs: 0, endMs: 500, confidence: 0.55),
      ],
    );
    final report = analyzer.analyze(
      surah: 1,
      ayahFrom: 2,
      ayahTo: 2,
      mode: SessionMode.specificAyahs,
      durationMs: 1000,
      expectedAyahWords: const [
        ['الْحَمْدُ', 'لِلَّهِ'],
      ],
      transcript: transcript,
    );
    expect(report.confirmedErrors, 0);
  });

  test('expected rule positions are derived from text alone', () {
    final rules = analyzer.expectedRules(['مِنْ', 'شَرِّ']);
    expect(rules.any((r) => r.rule.toString().contains('ikhfa')), isTrue);
  });
}
