import 'models.dart';

/// Confidence policy — the anti-false-positive gate.
///
/// Thresholds (tunable, recorded here, not hidden in code):
///   >= 0.90 confirmed, 0.70–0.90 probable, 0.40–0.70 needsHumanReview,
///   < 0.40 (or no evidence at all) notAssessed.
/// Nothing below 0.90 is ever shown as a confirmed error, and nothing
/// below 0.70 reduces a score. Pitch, beauty of voice, reading speed
/// within the allowed range, normal breathing and recording noise are
/// NEVER scored as recitation errors.
class ConfidencePolicy {
  static const double confirmedAt = 0.90;
  static const double probableAt = 0.70;
  static const double reviewAt = 0.40;

  static ConfidenceLevel fromScore(double? score) {
    if (score == null) return ConfidenceLevel.notAssessed;
    if (score >= confirmedAt) return ConfidenceLevel.confirmed;
    if (score >= probableAt) return ConfidenceLevel.probable;
    if (score >= reviewAt) return ConfidenceLevel.needsHumanReview;
    return ConfidenceLevel.notAssessed;
  }

  /// Combines independent evidence (e.g. ASR confidence + acoustic
  /// evidence). A single weak signal can never produce "confirmed".
  static double combine(List<double> evidences) {
    if (evidences.isEmpty) return 0.0;
    var p = 1.0;
    for (final e in evidences) {
      p *= (1.0 - e.clamp(0.0, 1.0));
    }
    return 1.0 - p;
  }
}
