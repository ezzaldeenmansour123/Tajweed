import 'package:flutter_test/flutter_test.dart';
import 'package:tajweed/features/recitation/engine/audio_quality.dart';

void main() {
  final analyzer = AudioQualityAnalyzer();

  test('silence is unusable', () {
    final q = analyzer.analyze(List.filled(16000, 0), 1000);
    expect(q.verdict, AudioQualityVerdict.unusable);
    expect(q.rms, 0.0);
  });

  test('clean loud signal is good', () {
    final q = analyzer.analyze(List.filled(16000, 10000), 1000);
    expect(q.verdict, AudioQualityVerdict.good);
    expect(q.clippingRatio, 0.0);
    expect(q.silenceRatio, 0.0);
  });

  test('clipped signal is flagged, not good', () {
    final q = analyzer.analyze(List.filled(16000, 32767), 1000);
    expect(q.verdict, isNot(AudioQualityVerdict.good));
    expect(q.reasons.any((r) => r.contains('تشبع')), isTrue);
  });

  test('empty recording is unusable', () {
    final q = analyzer.analyze([], 0);
    expect(q.verdict, AudioQualityVerdict.unusable);
  });
}
