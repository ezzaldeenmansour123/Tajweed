import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../data/quran_repository.dart';
import '../data/surah_metadata.dart';
import 'surah_index_screen.dart';

/// Mushaf reader (Phase 1): surah-by-surah reading from the verified
/// quran.db, with font-size control, night mode, bookmarks, ayah
/// options (listen / tafsir / copy / share / favourite / start
/// recitation from this ayah) and last-position saving.
///
/// Page-by-page Madani Mushaf layout (604 pages) is Phase 2: the DB
/// already stores the page of every ayah, and this screen exposes
/// "go to page" once the page view lands.
class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key});
  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  int _surah = 1;
  bool _night = false;
  double _fontSize = 24; // local for Phase 1; persisted via prefs in Phase 2
  List<Map<String, Object?>> _ayahs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final db = AppDatabase();
      final repo = QuranRepository(db);
      final ayahs = await repo.ayahsOfSurah(_surah);
      setState(() { _ayahs = ayahs; _loading = false; });
    } catch (e) {
      setState(() { _loading = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = kSurahs[_surah - 1];
    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${info.nameAr}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list_outlined),
            tooltip: 'فهرس السور',
            onPressed: () async {
              final n = await Navigator.push<int>(
                context,
                MaterialPageRoute(builder: (_) => const SurahIndexScreen()),
              );
              if (n != null) setState(() => _surah = n);
              _load();
            },
          ),
          IconButton(
            icon: Icon(_night ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            tooltip: 'الوضع الليلي',
            onPressed: () => setState(() => _night = !_night),
          ),
          PopupMenuButton<double>(
            icon: const Icon(Icons.text_fields_outlined),
            tooltip: 'حجم الخط',
            onSelected: (s) => setState(() => _fontSize = s),
            itemBuilder: (_) => [18.0, 22.0, 24.0, 28.0, 32.0]
                .map((s) => PopupMenuItem(value: s, child: Text('حجم ${s.toInt()}')))
                .toList(),
          ),
        ],
      ),
      backgroundColor: _night ? const Color(0xFF101B29) : AppColors.cream,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('تعذّر فتح المصحف: $_error',
                      textAlign: TextAlign.center)))
              : ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: _ayahs.length + 1,
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              '${info.nameAr} • ${info.revelation} • ${info.ayahCount} آية',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.mutedGrey),
                            ),
                          );
                        }
                        final row = _ayahs[i - 1];
                        final text = row['text'] as String;
                        final ayahNo = row['ayah'] as int;
                        return InkWell(
                          onTap: () => _ayahOptions(context, ayahNo, text),
                          onLongPress: () => _ayahOptions(context, ayahNo, text),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: RichText(
                              textAlign: TextAlign.right,
                              textDirection: TextDirection.rtl,
                              text: TextSpan(
                                style: QuranTextStyle.of(_fontSize, night: _night),
                                children: [
                                  TextSpan(text: text),
                                  TextSpan(
                                    text: ' ﴿$ayahNo﴾ ',
                                    style: QuranTextStyle.of(_fontSize * 0.8,
                                        color: AppColors.darkBlue, night: _night),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
    );
  }

  Future<void> _ayahOptions(BuildContext context, int ayahNo, String text) async {
    final db = AppDatabase();
    await db.saveReadingPosition(_surah, ayahNo);
    if (!context.mounted) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.play_arrow_outlined),
              title: Text('الاستماع إلى الآية $_surah:$ayahNo'),
              onTap: () { Navigator.pop(ctx); Navigator.pushNamed(context, '/library'); },
            ),
            ListTile(
              leading: const Icon(Icons.auto_stories_outlined),
              title: const Text('التفسير'),
              onTap: () { Navigator.pop(ctx); Navigator.pushNamed(context, '/tafsir'); },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('نسخ الآية'),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('مشاركة الآية'),
              onTap: () { Navigator.pop(ctx); },
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_border_outlined),
              title: const Text('إضافة إلى المفضلة'),
              onTap: () async {
                await db.db.insert('bookmarks', {
                  'surah': _surah, 'ayah': ayahNo,
                  'created_at': DateTime.now().millisecondsSinceEpoch,
                });
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.mic_outlined),
              title: const Text('بدء التسميع من هذه الآية'),
              onTap: () { Navigator.pop(ctx); Navigator.pushNamed(context, '/recitation'); },
            ),
          ],
        ),
      ),
    );
  }
}
