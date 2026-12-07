import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart' show LoopMode;

import '../../../core/db/app_database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/audio_download_service.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';
import '../data/reciters.dart';

/// Audio player for one surah with one reciter.
///
/// Verse-by-verse editions: a playlist of ayah sources (downloaded
/// file when present, otherwise the verified AlQuranCloud stream),
/// with ayah navigation, repeat-ayah / repeat-surah, speed and the
/// current ayah text on screen. Surah editions: one source with a
/// seek bar. Errors are shown honestly — the screen never pretends
/// to play audio that is not there.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.reciter,
    required this.surah,
    this.startAyah = 1,
  });

  factory PlayerScreen.fromArgs(PlayerArgs args) => PlayerScreen(
        reciter: reciterById(args.reciterId),
        surah: args.surah,
        startAyah: args.startAyah,
      );

  final Reciter reciter;
  final int surah;
  final int startAyah;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final _player = AudioPlayerService();
  final _downloads = AudioDownloadService();
  bool _loading = true;
  String? _error;
  bool _started = false;
  int _currentAyah = 1;
  double _speed = 1.0;
  LoopMode _loop = LoopMode.off;
  List<Map<String, Object?>> _ayahs = [];
  bool _downloaded = false;

  bool get _isVerse => widget.reciter.kind == ReciterAudioKind.verseByVerse;

  @override
  void initState() {
    super.initState();
    _currentAyah = widget.startAyah;
    _prepare();
    _player.currentIndex.listen((index) {
      if (index != null && mounted && _isVerse) {
        setState(() => _currentAyah = index + 1);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      final db = AppDatabase();
      _ayahs = await db.ayahsOfSurah(widget.surah);
      _downloaded = await _downloads.isSurahDownloaded(
        widget.reciter,
        widget.surah,
      );
      if (_isVerse) {
        final items = <({String source, bool isFile})>[];
        for (final row in _ayahs) {
          final ayahNo = row['ayah'] as int;
          final local = await _downloads.localAyahPath(
            widget.reciter.id,
            widget.surah,
            ayahNo,
          );
          if (local != null) {
            items.add((source: local, isFile: true));
          } else {
            final global = await db.globalAyahNumber(widget.surah, ayahNo);
            if (global == null) throw StateError('رقم الآية غير معروف');
            items.add((source: widget.reciter.ayahUrl(global), isFile: false));
          }
        }
        await _player.setPlaylist(
          items,
          initialIndex: (widget.startAyah - 1).clamp(0, items.length - 1),
        );
      } else {
        final local = await _downloads.localSurahPath(
          widget.reciter.id,
          widget.surah,
        );
        if (local != null) {
          await _player.setPlaylist([(source: local, isFile: true)]);
        } else {
          await _player.setPlaylist([
            (source: widget.reciter.surahUrl(widget.surah), isFile: false),
          ]);
        }
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'تعذّر تجهيز الصوت: $e';
        });
      }
    }
  }

  Future<void> _toggle() async {
    try {
      if (_player.isPlaying) {
        await _player.pause();
      } else {
        await _player.play();
        _started = true;
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تعذّر التشغيل — تحقق من الاتصال بالإنترنت أو نزّل السورة أولاً. ($e)',
          ),
        ),
      );
    }
  }

  String get _currentAyahText {
    if (!_isVerse || _ayahs.isEmpty) return '';
    final idx = (_currentAyah - 1).clamp(0, _ayahs.length - 1);
    return _ayahs[idx]['text'] as String? ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final info = kSurahs[widget.surah - 1];
    return Scaffold(
      appBar:
          AppBar(title: Text('${widget.reciter.nameAr} — سورة ${info.nameAr}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.headphones_outlined,
                        size: 56,
                        color: AppColors.darkBlue,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'سورة ${info.nameAr}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _downloaded
                            ? 'يُشغَّل من التنزيلات على جهازك (دون إنترنت)'
                            : 'بث مباشر — نزّل السورة للاستماع دون إنترنت',
                        style: const TextStyle(
                          color: AppColors.mutedGrey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_isVerse) ...[
                        Text(
                          'الآية $_currentAyah من ${info.ayahCount}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.darkBlue,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Text(
                              _currentAyahText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 22,
                                height: 2.0,
                              ),
                            ),
                          ),
                        ),
                      ] else
                        const Expanded(
                          child: Center(
                            child: Text(
                              'تسجيل السورة كاملة بصوت القارئ',
                              style: TextStyle(color: AppColors.mutedGrey),
                            ),
                          ),
                        ),
                      StreamBuilder<Duration?>(
                        stream: _player.duration,
                        builder: (context, durSnap) {
                          final total = durSnap.data ?? Duration.zero;
                          return StreamBuilder<Duration>(
                            stream: _player.position,
                            builder: (context, posSnap) {
                              final pos = posSnap.data ?? Duration.zero;
                              final max = total.inMilliseconds.toDouble();
                              final value = max <= 0
                                  ? 0.0
                                  : pos.inMilliseconds
                                      .clamp(0, total.inMilliseconds)
                                      .toDouble();
                              return Column(
                                children: [
                                  Slider(
                                    value: value,
                                    max: max <= 0 ? 1 : max,
                                    onChanged: max <= 0
                                        ? null
                                        : (v) => _player.seek(
                                              Duration(milliseconds: v.round()),
                                            ),
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(_fmt(pos)),
                                      Text(_fmt(total)),
                                    ],
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: Icon(
                              _loop == LoopMode.one
                                  ? Icons.repeat_one_outlined
                                  : _loop == LoopMode.all
                                      ? Icons.repeat_on_outlined
                                      : Icons.repeat_outlined,
                            ),
                            tooltip: _loop == LoopMode.off
                                ? 'تكرار'
                                : _loop == LoopMode.one
                                    ? 'تكرار الآية'
                                    : 'تكرار السورة',
                            onPressed: () async {
                              final next = switch (_loop) {
                                LoopMode.off => LoopMode.one,
                                LoopMode.one => LoopMode.all,
                                LoopMode.all => LoopMode.off,
                              };
                              setState(() => _loop = next);
                              await _player.setLoopMode(next);
                            },
                          ),
                          if (_isVerse) ...[
                            IconButton(
                              icon: const Icon(Icons.skip_next_outlined),
                              tooltip: 'الآية التالية',
                              onPressed: () => _player.next(),
                            ),
                          ],
                          IconButton.filled(
                            iconSize: 36,
                            icon: Icon(
                              _player.isPlaying
                                  ? Icons.pause_outlined
                                  : Icons.play_arrow_outlined,
                            ),
                            onPressed: _toggle,
                          ),
                          if (_isVerse) ...[
                            IconButton(
                              icon: const Icon(Icons.skip_previous_outlined),
                              tooltip: 'الآية السابقة',
                              onPressed: () => _player.previous(),
                            ),
                          ],
                          IconButton(
                            icon: const Icon(Icons.stop_outlined),
                            tooltip: 'إيقاف',
                            onPressed: () async {
                              await _player.stop();
                              setState(() => _started = false);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('السرعة'),
                          const SizedBox(width: 8),
                          DropdownButton<double>(
                            value: _speed,
                            items: [0.75, 1.0, 1.25, 1.5]
                                .map(
                                  (s) => DropdownMenuItem(
                                      value: s, child: Text('×$s')),
                                )
                                .toList(),
                            onChanged: (s) async {
                              if (s == null) return;
                              setState(() => _speed = s);
                              await _player.setSpeed(s);
                            },
                          ),
                          if (_started) const SizedBox.shrink(),
                        ],
                      ),
                    ],
                  ),
                ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
