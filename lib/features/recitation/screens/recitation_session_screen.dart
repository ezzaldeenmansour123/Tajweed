import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../core/theme/app_theme.dart';
import '../engine/models.dart';
import '../engine/recitation_analyzer.dart';
import '../../quran_reader/data/surah_metadata.dart';
import 'recitation_report_screen.dart';

/// Recording session: live mic level (real amplitude stream), timer,
/// pause / stop / re-record. The UI stays calm during recording — no
/// result is shown until the session ends and analysis runs.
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
          setState(() {
            _amplitudes.add((a.current + 60).clamp(0, 60) / 60);
            if (_amplitudes.length > 60) _amplitudes.removeAt(0);
          });
        });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _seconds++);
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
        setState(() => _seconds++);
      });
    } else {
      await _recorder.pause();
      _timer?.cancel();
    }
    setState(() => _paused = !_paused);
  }

  Future<void> _finish() async {
    setState(() => _analyzing = true);
    await _recorder.stop();
    _timer?.cancel();
    await _ampSub?.cancel();
    // Phase 1: no ASR model is installed, so the audio layers are
    // honestly notAssessed. The report says so plainly.
    final analyzer = RecitationAnalyzer();
    final report = analyzer.analyze(
      surah: widget.surah,
      ayahFrom: widget.ayahFrom,
      ayahTo: widget.ayahTo,
      mode: widget.mode,
      durationMs: _seconds * 1000,
      expectedAyahWords: const [],
      transcript: null,
      audioQuality: null,
    );
    if (!mounted) return;
    setState(() => _analyzing = false);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => RecitationReportScreen(report: report)),
    );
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
            // Live waveform from real mic amplitude.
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
