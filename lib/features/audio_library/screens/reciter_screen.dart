import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/router/app_router.dart';
import '../../../core/services/audio_download_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';
import '../data/reciters.dart';

/// One reciter's page: play any surah (stream or downloaded file) and
/// download surahs for offline listening. Reciters without a verified
/// source edition show their honest status and no fake buttons.
class ReciterScreen extends StatefulWidget {
  const ReciterScreen({super.key, required this.reciter});
  final Reciter reciter;

  @override
  State<ReciterScreen> createState() => _ReciterScreenState();
}

class _ReciterScreenState extends State<ReciterScreen> {
  final _downloads = AudioDownloadService();
  final _downloaded = <int, bool>{};
  final _progress = <int, double>{};
  StreamSubscription<AudioDownloadProgress>? _sub;
  int? _downloadingSurah;

  @override
  void initState() {
    super.initState();
    _loadDownloaded();
    _sub = _downloads.progress.listen((p) {
      if (!mounted) return;
      final surah = _downloadingSurah;
      if (surah == null) return;
      setState(() {
        if (p.error != null) {
          _progress.remove(surah);
          _downloadingSurah = null;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('فشل التنزيل: ${p.error}')),
          );
        } else if (p.complete) {
          _downloaded[surah] = true;
          _progress.remove(surah);
          _downloadingSurah = null;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('اكتمل التنزيل — يمكنك الاستماع دون إنترنت'),
            ),
          );
        } else {
          _progress[surah] = p.fraction;
        }
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _loadDownloaded() async {
    if (!widget.reciter.isAvailable) return;
    for (final s in kSurahs) {
      _downloaded[s.number] = await _downloads.isSurahDownloaded(
        widget.reciter,
        s.number,
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _download(int surah) async {
    setState(() {
      _downloadingSurah = surah;
      _progress[surah] = 0;
    });
    await _downloads.downloadSurah(widget.reciter, surah);
  }

  Future<void> _deleteDownload(int surah) async {
    await _downloads.deleteSurahDownload(widget.reciter, surah);
    if (mounted) setState(() => _downloaded[surah] = false);
  }

  @override
  Widget build(BuildContext context) {
    final reciter = widget.reciter;
    return Scaffold(
      appBar: AppBar(title: Text(reciter.nameAr)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.info_outline,
                color: AppColors.darkBlue,
              ),
              title: const Text('حالة التسجيلات'),
              subtitle: Text(
                reciter.isAvailable
                    ? '${reciter.availabilityLabelAr}\nالمصدر: AlQuranCloud (طبعة ${reciter.edition}) — التسجيلات حقوق أصحابها، والتطبيق يشغّلها وينزّلها للاستماع الشخصي فقط.'
                    : reciter.availabilityLabelAr,
              ),
            ),
          ),
          if (!reciter.isAvailable)
            const Card(
              child: ListTile(
                leading: Icon(Icons.hourglass_empty_outlined),
                title: Text('لا توجد تسجيلات متاحة لهذا القارئ بعد'),
                subtitle: Text(
                  'سنضيفه عند توفره من مصدر موثق. جرّب قارئاً آخر من المكتبة — 17 قارئاً متاحون الآن.',
                ),
              ),
            )
          else
            ...kSurahs.map((s) {
              final isDownloaded = _downloaded[s.number] ?? false;
              final progress = _progress[s.number];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.palePink,
                    foregroundColor: AppColors.darkBlue,
                    child: Text('${s.number}'),
                  ),
                  title: Text('سورة ${s.nameAr}'),
                  subtitle: Text(
                    progress != null
                        ? 'جارٍ التنزيل… ${(progress * 100).round()}٪'
                        : isDownloaded
                            ? '${s.ayahCount} آية • منزّلة على الجهاز'
                            : '${s.ayahCount} آية • بث مباشر',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.play_arrow_outlined),
                        tooltip: 'تشغيل',
                        onPressed: () => Navigator.pushNamed(
                          context,
                          AppRouter.player,
                          arguments: PlayerArgs(
                            reciterId: reciter.id,
                            surah: s.number,
                          ),
                        ),
                      ),
                      if (progress != null)
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (isDownloaded)
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'حذف التنزيل',
                          onPressed: () => _deleteDownload(s.number),
                        )
                      else
                        IconButton(
                          icon: const Icon(Icons.download_outlined),
                          tooltip: 'تنزيل للاستماع دون إنترنت',
                          onPressed: _downloadingSurah == null
                              ? () => _download(s.number)
                              : null,
                        ),
                    ],
                  ),
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRouter.player,
                    arguments: PlayerArgs(
                      reciterId: reciter.id,
                      surah: s.number,
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
