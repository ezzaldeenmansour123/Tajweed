import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../tafsir/data/tafsir_repository.dart';

/// Download centre: what is installed, what can be downloaded, and
/// what is honestly unavailable. Downloads happen only on explicit
/// user action, are verified (edition + 114 surahs + 6236 ayahs for
/// tafsir books; SHA-256 recorded for audio files), and work offline
/// afterwards.
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  final _repo = TafsirRepository();
  final _db = AppDatabase();
  final _downloaded = <String, bool>{};
  String? _busyBook;
  double _progress = 0;
  Future<List<Map<String, Object?>>>? _downloadsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final b in kTafsirBooks) {
      if (b.downloadable) _downloaded[b.id] = await _repo.isDownloaded(b.id);
    }
    _downloadsFuture = _db.downloads();
    if (mounted) setState(() {});
  }

  Future<void> _download(TafsirBook book) async {
    setState(() {
      _busyBook = book.id;
      _progress = 0;
    });
    try {
      await _repo.downloadBook(book, onProgress: (f) {
        if (mounted) setState(() => _progress = f);
      });
      _downloaded[book.id] = true;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('اكتمل تنزيل ${book.title} — يعمل الآن دون إنترنت')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('فشل التنزيل: $e')));
      }
    } finally {
      if (mounted) setState(() => _busyBook = null);
    }
  }

  Future<void> _delete(TafsirBook book) async {
    await _db.deleteDownloadedTafsirBook(book.id);
    _downloaded[book.id] = false;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مركز التنزيلات')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: AppColors.darkBlue),
              title: Text('تنزيل بموافقتك فقط'),
              subtitle: Text(
                  'لا يُنزَّل شيء تلقائياً. كتب التفسير تُتحقق من اكتمالها (114 سورة و6236 آية) قبل حفظها، وملفات الصوت تُسجَّل بصمتها SHA-256 عند اكتمالها.'),
            ),
          ),
          const Card(
            child: ListTile(
              leading:
                  Icon(Icons.menu_book_outlined, color: AppColors.darkBlue),
              title: Text('المصحف العثماني + فهرس البحث'),
              subtitle: Text(
                  'مثبّت داخل التطبيق ويُتحقق من سلامته عند كل تشغيل (6236 آية)'),
              trailing:
                  Icon(Icons.check_circle_outlined, color: AppColors.success),
            ),
          ),
          ...kTafsirBooks.map((b) {
            final downloaded = b.bundled || (_downloaded[b.id] ?? false);
            return Card(
              child: ListTile(
                leading: const Icon(Icons.auto_stories_outlined,
                    color: AppColors.darkBlue),
                title: Text(b.title),
                subtitle: Text(
                  b.bundled
                      ? '${b.author}\nمثبّت داخل التطبيق — يعمل دون إنترنت'
                      : downloaded
                          ? '${b.author}\nمنزّل على الجهاز — يعمل دون إنترنت'
                          : b.downloadable
                              ? '${b.author}\nمتاح للتنزيل من المصدر الموثق'
                              : '${b.author}\nغير متاح من المصدر الموثق بعد',
                ),
                isThreeLine: true,
                trailing: b.bundled
                    ? const Icon(Icons.check_circle_outlined,
                        color: AppColors.success)
                    : _busyBook == b.id
                        ? SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                                value: _progress == 0 ? null : _progress),
                          )
                        : downloaded
                            ? IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip: 'حذف التنزيل',
                                onPressed: () => _delete(b),
                              )
                            : b.downloadable
                                ? FilledButton(
                                    onPressed: () => _download(b),
                                    child: const Text('تنزيل'),
                                  )
                                : const Icon(Icons.hourglass_empty_outlined,
                                    color: AppColors.mutedGrey),
              ),
            );
          }),
          Card(
            child: ListTile(
              leading: const Icon(Icons.library_books_outlined,
                  color: AppColors.darkBlue),
              title: const Text('تسجيلات القراء'),
              subtitle: const Text(
                  '17 قارئاً متاحون — نزّل السور من صفحة كل قارئ للاستماع دون إنترنت'),
              trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
              onTap: () => Navigator.pushNamed(context, AppRouter.library),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.mic_outlined, color: AppColors.mutedGrey),
              title: Text('نموذج التعرف الصوتي للتسميع'),
              subtitle: Text(
                  'غير متاح بعد: لا يوجد نموذج موثق الدقة للقرآن يمكن تضمينه بمسؤولية حتى الآن. يعمل التسميع حالياً بتحليل جودة التسجيل وقواعد التجويد المتوقعة من النص، ومطابقة الكلمات تبقى «لم تُقيَّم» دون نتائج مخترعة.'),
              trailing: Icon(Icons.hourglass_empty_outlined,
                  color: AppColors.mutedGrey),
            ),
          ),
          const SizedBox(height: 12),
          const Text('تنزيلاتك الصوتية',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.darkBlue)),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, Object?>>>(
            future: _downloadsFuture,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows =
                  (snap.data ?? []).where((r) => r['kind'] == 'audio').toList();
              if (rows.isEmpty) {
                return const Text('لا توجد سور منزّلة بعد',
                    style: TextStyle(color: AppColors.mutedGrey));
              }
              return Column(
                children: rows.map((r) {
                  final bytes = (r['downloaded_bytes'] as int?) ?? 0;
                  final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.audio_file_outlined),
                      title: Text(r['label'] as String),
                      subtitle: Text(r['status'] == 'complete'
                          ? 'مكتمل — $mb MB على الجهاز'
                          : 'الحالة: ${r['status']}'),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
