import 'package:flutter_test/flutter_test.dart';
import 'package:tajweed/features/recitation/engine/confidence.dart';
import 'package:tajweed/features/recitation/engine/models.dart';

void main() {
  test(
      'thresholds: 0.90 confirmed, 0.70 probable, 0.40 review, below not assessed',
      () {
    expect(ConfidencePolicy.fromScore(0.95), ConfidenceLevel.confirmed);
    expect(ConfidencePolicy.fromScore(0.90), ConfidenceLevel.confirmed);
    expect(ConfidencePolicy.fromScore(0.89), ConfidenceLevel.probable);
    expect(ConfidencePolicy.fromScore(0.70), ConfidenceLevel.probable);
    expect(ConfidencePolicy.fromScore(0.50), ConfidenceLevel.needsHumanReview);
    expect(ConfidencePolicy.fromScore(0.20), ConfidenceLevel.notAssessed);
    expect(ConfidencePolicy.fromScore(null), ConfidenceLevel.notAssessed);
  });

  test('a single weak signal can never combine into confirmed', () {
    expect(ConfidencePolicy.combine([0.5]), 0.5);
    expect(ConfidencePolicy.combine([]), 0.0);
    expect(ConfidencePolicy.combine([0.9, 0.9]), closeTo(0.99, 0.001));
  });

  test('only confirmed findings reduce a score', () {
    expect(ConfidenceLevel.confirmed.scoreWeight, 1.0);
    expect(ConfidenceLevel.probable.scoreWeight, 0.0);
    expect(ConfidenceLevel.needsHumanReview.scoreWeight, 0.0);
    expect(ConfidenceLevel.notAssessed.scoreWeight, 0.0);
  });
}
