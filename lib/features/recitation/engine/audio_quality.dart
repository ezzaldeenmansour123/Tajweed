import 'dart:math' as math;

/// Real, model-free audio quality metrics computed from raw PCM samples
/// (16-bit mono). These describe the RECORDING, never the recitation:
/// a poor recording must trigger "re-record", never invented findings.
class AudioQuality {
  const AudioQuality({
    required this.durationMs,
    required this.rms,
    required this.peak,
    required this.clippingRatio,
    required this.silenceRatio,
    required this.verdict,
    required this.reasons,
  });
  final int durationMs;
  final double rms; // 0..1
  final double peak; // 0..1
  final double clippingRatio;
  final double silenceRatio;
  final AudioQualityVerdict verdict;
  final List<String> reasons;
}

enum AudioQualityVerdict { good, poor, unusable }

extension AudioQualityVerdictX on AudioQualityVerdict {
  String get labelAr => switch (this) {
        AudioQualityVerdict.good => 'جودة جيدة',
        AudioQualityVerdict.poor => 'جودة ضعيفة',
        AudioQualityVerdict.unusable => 'غير صالح للتحليل — أعد التسجيل',
      };
}

class AudioQualityAnalyzer {
  static const int sampleRate = 16000;

  AudioQuality analyze(List<int> pcm16, int durationMs) {
    if (pcm16.isEmpty || durationMs <= 0) {
      return const AudioQuality(
        durationMs: 0,
        rms: 0,
        peak: 0,
        clippingRatio: 0,
        silenceRatio: 1,
        verdict: AudioQualityVerdict.unusable,
        reasons: ['التسجيل فارغ'],
      );
    }
    var sumSq = 0.0;
    var peak = 0;
    var clipped = 0;
    var silent = 0;
    for (final s in pcm16) {
      final a = s.abs();
      sumSq += s * s;
      if (a > peak) peak = a;
      if (a >= 32767) clipped++;
      if (a < 200) silent++;
    }
    final rms = math.sqrt(sumSq / pcm16.length) / 32768.0;
    final reasons = <String>[];
    if (rms < 0.02) reasons.add('مستوى الصوت منخفض جداً');
    if (clipped / pcm16.length > 0.01)
      reasons.add('تشبع صوتي (قصّ) في التسجيل');
    if (silent / pcm16.length > 0.6) reasons.add('معظم التسجيل صامت');
    if (durationMs < 1000) reasons.add('التسجيل قصير جداً');
    final verdict = reasons.length >= 2 || rms < 0.005
        ? AudioQualityVerdict.unusable
        : reasons.isEmpty
            ? AudioQualityVerdict.good
            : AudioQualityVerdict.poor;
    return AudioQuality(
      durationMs: durationMs,
      rms: rms,
      peak: peak / 32768.0,
      clippingRatio: clipped / pcm16.length,
      silenceRatio: silent / pcm16.length,
      verdict: verdict,
      reasons: reasons,
    );
  }
}
