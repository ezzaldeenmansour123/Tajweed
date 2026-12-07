import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';
import '../engine/audio_quality.dart';
import '../engine/models.dart';
import '../engine/recitation_analyzer.dart';
import '../engine/tajweed_rules.dart';
import 'recitation_report_screen.dart';

/// Recording session: live mic level (real amplitude stream), timer,
/// pause / stop / re-record. On finish the recorded WAV is really
/// analysed (PCM quality metrics), the expected ayah words are loaded
/// from the verified database, expected tajweed rule positions are
/// derived from the text, and the session + report are saved.
/// Word-matching stays honestly notAssessed (no validated ASR model).
class RecitationSessionScreen extends StatefulWidget {
  const RecitationSessionScreen({
    super.key,
    required this.surah,
    required this.ayahFrom,
    required this.ayahTo,
    required this.mode,
  });
  final int surah;
  final int ayahFrom;
  final int ayahTo;
  final SessionMode mode;
  @override
  State<RecitationSessionScreen> createState() =>
      _RecitationSessionScreenState();
}

class _RecitationSessionScreenState extends State<RecitationSessionScreen> {
  final _recorder = AudioRecorder();
  final _amplitudes = <double>[];
  StreamSubscription<Amplitude>? _ampSub;
  Timer? _timer;
  int _seconds = 0;
  bool _recording = false;
  bool _paused = false;
  bool _analyzing = false;
  String? _path;
  List<({int ayah, String text})> _ayahTexts = [];

  bool get _showText => widget.mode == SessionMode.withText;

  @override
  void initState() {
    super.initState();
    _loadTexts();
  }

  Future<void> _loadTexts() async {
    try {
      final rows = await AppDatabase().ayahsOfSurah(widget.surah);
      final items = rows
          .where((r) =>
              (r['ayah'] as int) >= widget.ayahFrom &&
              (r['ayah'] as int) <= widget.ayahTo)
          .map((r) => (ayah: r['ayah'] as int, text: r['text'] as String))
          .toList();
      if (mounted) setState(() => _ayahTexts = items);
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ampSub?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (!await _recorder.hasPermission()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يلزم إذن الميكروفون لبدء التسميع')),
      );
      return;
    }
    final dir = await getApplicationDocumentsDirectory();
    _path =
        '${dir.path}/recitations/${DateTime.now().millisecondsSinceEpoch}.wav';
    await Directory('${dir.path}/recitations').create(recursive: true);
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: _path!,
    );
    _ampSub = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 100))
        .listen((a) {
      if (!mounted) return;
      setState(() {
        _amplitudes.add((a.current + 60).clamp(0, 60) / 60);
        if (_amplitudes.length > 60) _amplitudes.removeAt(0);
      });
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
    setState(() {
      _recording = true;
      _paused = false;
    });
  }

  Future<void> _pauseResume() async {
    if (_paused) {
      await _recorder.resume();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _seconds++);
      });
    } else {
      await _recorder.pause();
      _timer?.cancel();
    }
    setState(() => _paused = !_paused);
  }

  /// Parses a 16-bit PCM WAV file into samples. Returns null when the
  /// file is not a readable PCM WAV.
  List<int>? _readWavPcm16(Uint8List bytes) {
    if (bytes.length < 44) return null;
    final data = ByteData.sublistView(bytes);
    // Find the 'data' chunk.
    var offset = 12;
    while (offset + 8 <= bytes.length) {
      final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final size = data.getUint32(offset + 4, Endian.little);
      if (id == 'data') {
        final start = offset + 8;
        final end = (start + size).clamp(0, bytes.length);
        final samples = <int>[];
        for (var i = start; i + 1 < end; i += 2) {
          samples.add(data.getInt16(i, Endian.little));
        }
        return samples;
      }
      offset += 8 + size + (size.isOdd ? 1 : 0);
    }
    return null;
  }

  Future<void> _finish() async {
    setState(() => _analyzing = true);
    final recordedPath = await _recorder.stop();
    _timer?.cancel();
    await _ampSub?.cancel();
    final path = recordedPath ?? _path;
    try {
      // Real audio-quality analysis from the recorded PCM.
      AudioQuality? quality;
      var durationMs = _seconds * 1000;
      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          final samples = _readWavPcm16(await file.readAsBytes());
          if (samples != null && samples.isNotEmpty) {
            durationMs = (samples.length / 16).round();
            quality = AudioQualityAnalyzer().analyze(samples, durationMs);
          }
        }
      }
      // Expected words from the verified database text.
      final expectedWords = _ayahTexts
          .map((a) =>
              a.text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList())
          .toList();
      final analyzer = RecitationAnalyzer();
      final report = analyzer.analyze(
        surah: widget.surah,
        ayahFrom: widget.ayahFrom,
        ayahTo: widget.ayahTo,
        mode: widget.mode,
        durationMs: durationMs,
        expectedAyahWords: expectedWords,
        transcript: null,
        audioQuality: quality,
      );
      final rulesByAyah = <int, List<RulePosition>>{};
      for (var i = 0; i < _ayahTexts.length; i++) {
        rulesByAyah[_ayahTexts[i].ayah] =
            analyzer.expectedRules(expectedWords[i]);
      }
      // Persist the session + full report.
      final reportJson = jsonEncode({
        'surah': report.surah,
        'ayahFrom': report.ayahFrom,
        'ayahTo': report.ayahTo,
        'mode': report.mode.name,
        'durationMs': report.durationMs,
        'findings': report.findings
            .map((f) => {
                  'layer': f.layer.name,
                  'type': f.type,
                  'surah': f.surah,
                  'ayah': f.ayah,
                  'word': f.word,
                  'expected': f.expected,
                  'heard': f.heard,
                  'confidence': f.confidence.name,
                  'reason': f.reason,
                })
            .toList(),
        'layerStatus': {
          for (final e in report.layerStatus.entries) e.key.name: e.value.name
        },
        'scores': {for (final e in report.scores.entries) e.key.name: e.value},
        'improvementPlan': report.improvementPlan,
        'audioQuality': quality == null
            ? null
            : {
                'verdict': quality.verdict.name,
                'rms': quality.rms,
                'peak': quality.peak,
                'clippingRatio': quality.clippingRatio,
                'silenceRatio': quality.silenceRatio,
                'reasons': quality.reasons,
              },
        'expectedRules': {
          for (final e in rulesByAyah.entries)
            '${e.key}': e.value
                .map((r) => {
                      'rule': r.rule.labelAr,
                      'word': r.word,
                      'duration': r.duration,
                      'detail': r.detail,
                    })
                .toList()
        },
      });
      await AppDatabase().saveRecitationSession(
        surah: widget.surah,
        ayahFrom: widget.ayahFrom,
        ayahTo: widget.ayahTo,
        mode: widget.mode.name,
        durationMs: durationMs,
        reportJson: reportJson,
        audioPath: path,
      );
      if (!mounted) return;
      setState(() => _analyzing = false);
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RecitationReportScreen(
            report: report,
            expectedRulesByAyah: rulesByAyah,
            ayahTexts: {for (final a in _ayahTexts) a.ayah: a.text},
            audioPath: path,
            audioQuality: quality,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _analyzing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تعذّر تحليل الجلسة: $e')));
    }
  }

  String get _time =>
      '${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final info = kSurahs[widget.surah - 1];
    return Scaffold(
      appBar: AppBar(title: Text('تسميع — سورة ${info.nameAr}')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'الآيات ${widget.ayahFrom} – ${widget.ayahTo} • ${widget.mode.labelAr}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.mutedGrey),
            ),
            if (_showText && _ayahTexts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 180),
                child: SingleChildScrollView(
                  child: Column(
                    children: _ayahTexts
                        .map((a) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                '${a.text} ﴿${a.ayah}﴾',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 19,
                                    height: 1.9),
                              ),
                            ))
                        .toList(),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              _time,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w300,
                color: AppColors.darkBlue,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: _amplitudes.isEmpty
                    ? [
                        const Expanded(
                          child: Center(
                            child: Text(
                              '—',
                              style: TextStyle(color: AppColors.mutedGrey),
                            ),
                          ),
                        ),
                      ]
                    : _amplitudes
                        .map(
                          (a) => Expanded(
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 1,
                              ),
                              height: (a * 48).clamp(3, 48),
                              color: AppColors.darkBlue,
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _recording && !_paused ? Icons.mic : Icons.mic_off_outlined,
                  color: _recording ? AppColors.darkBlue : AppColors.mutedGrey,
                ),
                const SizedBox(width: 6),
                Text(
                  _recording
                      ? (_paused ? 'متوقف مؤقتاً' : 'يتم التسجيل…')
                      : 'جاهز للتسجيل',
                  style: const TextStyle(color: AppColors.mutedGrey),
                ),
              ],
            ),
            const Spacer(),
            if (_analyzing)
              const Center(child: CircularProgressIndicator())
            else if (!_recording)
              ElevatedButton.icon(
                icon: const Icon(Icons.mic_outlined),
                label: const Text('بدء التسجيل'),
                onPressed: _start,
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: Icon(
                        _paused
                            ? Icons.play_arrow_outlined
                            : Icons.pause_outlined,
                      ),
                      label: Text(_paused ? 'استئناف' : 'إيقاف مؤقت'),
                      onPressed: _pauseResume,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.stop_outlined),
                      label: const Text('إنهاء وتحليل'),
                      onPressed: _finish,
                    ),
                  ),
                ],
              ),
            if (_recording) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  await _recorder.stop();
                  _timer?.cancel();
                  await _ampSub?.cancel();
                  setState(() {
                    _recording = false;
                    _seconds = 0;
                    _amplitudes.clear();
                  });
                },
                child: const Text('إعادة التسجيل'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
