/// Abstract speech interface for the recitation engine.
///
/// The engine NEVER depends on one model. Any ASR implementation plugs
/// in here; the analyzer only trusts what the implementation reports
/// (word timings + per-word confidence). No implementation may invent a
/// transcript: when no model is loaded, [transcribe] throws
/// [AsrUnavailableException] and the session is reported as notAssessed
/// for the audio layers.
class AsrWord {
  const AsrWord({
    required this.text,
    required this.startMs,
    required this.endMs,
    required this.confidence,
  });
  final String text;
  final int startMs;
  final int endMs;
  final double confidence; // 0..1, per word
}

class AsrResult {
  const AsrResult({
    required this.words,
    required this.modelId,
    required this.meanConfidence,
  });
  final List<AsrWord> words;
  final String modelId;
  final double meanConfidence;
  List<String> get textWords => words.map((w) => w.text).toList();
}

class AsrUnavailableException implements Exception {
  const AsrUnavailableException(this.message);
  final String message;
  @override
  String toString() => 'AsrUnavailableException: $message';
}

abstract class AsrEngine {
  String get modelId;
  bool get isReady;
  Future<AsrResult> transcribe(String audioPath);
}

/// Used until a real model is downloaded + verified (see
/// docs/MODEL_EVALUATION.md). Refuses loudly instead of faking results.
class UnavailableAsrEngine implements AsrEngine {
  @override
  String get modelId => 'none';
  @override
  bool get isReady => false;
  @override
  Future<AsrResult> transcribe(String audioPath) async {
    throw const AsrUnavailableException(
      'لم يُنزَّل نموذج تعرّف صوتي بعد. نزّل النموذج من شاشة التنزيلات أولاً.',
    );
  }
}

/// ONNX Runtime adapter — Phase 1 is the interface + state machine only.
/// Loading a real .onnx model, running inference and producing word
/// timings is Phase 5 work, gated on the model evaluation in
/// docs/MODEL_EVALUATION.md. Until then [isReady] is false.
class OnnxAsrEngine implements AsrEngine {
  OnnxAsrEngine({required this.modelPath, required this.modelId});
  final String modelPath;
  @override
  final String modelId;
  @override
  bool get isReady => false; // becomes true only after a verified load

  @override
  Future<AsrResult> transcribe(String audioPath) async {
    throw const AsrUnavailableException(
      'محرك ONNX غير مهيأ: لم يُحمَّل نموذج موثّق بعد.',
    );
  }
}
