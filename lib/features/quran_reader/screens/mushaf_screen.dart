import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/db/app_database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../audio_library/data/reciters.dart';
import '../data/quran_repository.dart';
import '../data/surah_metadata.dart';
import 'surah_index_screen.dart';

/// Mushaf reader: surah-by-surah reading from the verified quran.db.
/// Opens at the requested ayah (or the saved reading position),
/// scrolls to it and highlights it. Font size and night mode are the
/// persisted app preferences. Tapping an ayah saves the reading
/// position and offers: listen (real player), tafsir (at this ayah),
/// copy, share, bookmark toggle, memorized toggle, recitation.
class MushafScreen extends StatefulWidget {
  const MushafScreen({
    super.key,
    this.prefs,
    this.initialSurah,
    this.initialAyah,
  });
  final PreferencesService? prefs;
  final int? initialSurah;
  final int? initialAyah;

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  late final PreferencesService _prefs;
  int _surah = 1;
  int? _highlightAyah;
  List<Map<String, Object?>> _ayahs = [];
  bool _loading = true;
  String? _error;
  final _keys = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _prefs = widget.prefs ?? PreferencesService();
    _init();
  }

  Future<void> _init() async {
    var surah = widget.initialSurah;
    var ayah = widget.initialAyah;
    if (surah == null) {
      try {
        final pos = await AppDatabase().readingPosition();
        if (pos != null) {
          surah = pos['surah'] as int;
          ayah = pos['ayah'] as int;
        }
      } catch (_) {}
    }
    _surah = (surah ?? 1).clamp(1, 114);
    _highlightAyah = ayah;
    await _load(scrollTo: ayah);
  }

  Future<void> _load({int? scrollTo}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = QuranRepository(AppDatabase());
      final ayahs = await repo.ayahsOfSurah(_surah);
      _keys.clear();
      for (final row in ayahs) {
        _keys[row['ayah'] as int] = GlobalKey();
      }
      if (!mounted) return;
      setState(() {
        _ayahs = ayahs;
        _loading = false;
      });
      if (scrollTo != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final key = _keys[scrollTo];
          final ctx = key?.currentContext;
          if (ctx != null) {
            Scrollable.ensureVisible(ctx,
                alignment: 0.2, duration: const Duration(milliseconds: 350));
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _openSurah(int surah, {int? ayah}) async {
    setState(() {
      _surah = surah.clamp(1, 114);
      _highlightAyah = ayah;
    });
    await AppDatabase().saveReadingPosition(_surah, ayah ?? 1);
    await _load(scrollTo: ayah);
  }

  @override
  Widget build(BuildContext context) {
    final info = kSurahs[_surah - 1];
    final dark = Theme.of(context).brightness == Brightness.dark;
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
              if (n != null) await _openSurah(n);
            },
          ),
          IconButton(
            icon: Icon(
                dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            tooltip: 'الوضع الليلي',
            onPressed: () =>
                _prefs.setThemeMode(dark ? ThemeMode.light : ThemeMode.dark),
          ),
          PopupMenuButton<double>(
            icon: const Icon(Icons.text_fields_outlined),
            tooltip: 'حجم الخط',
            onSelected: (s) => _prefs.setFontSize(s),
            itemBuilder: (_) => [18.0, 22.0, 24.0, 28.0, 32.0, 36.0]
                .map((s) =>
                    PopupMenuItem(value: s, child: Text('حجم ${s.toInt()}')))
                .toList(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('تعذّر فتح المصحف: $_error',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                            onPressed: () => _load(),
                            child: const Text('إعادة المحاولة')),
                      ],
                    ),
                  ),
                )
              : ValueListenableBuilder<double>(
                  valueListenable: _prefs.quranFontSize,
                  builder: (context, fontSize, _) => SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            '${info.nameAr} • ${info.revelation} • ${info.ayahCount} آية',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.mutedGrey),
                          ),
                        ),
                        for (final row in _ayahs)
                          Builder(builder: (context) {
                            final text = row['text'] as String;
                            final ayahNo = row['ayah'] as int;
                            final highlighted = ayahNo == _highlightAyah;
                            return InkWell(
                              key: _keys[ayahNo],
                              onTap: () => _ayahOptions(ayahNo, text),
                              onLongPress: () => _ayahOptions(ayahNo, text),
                              child: Container(
                                decoration: highlighted
                                    ? BoxDecoration(
                                        color: AppColors.palePink,
                                        borderRadius: BorderRadius.circular(8),
                                      )
                                    : null,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 6, horizontal: 4),
                                child: RichText(
                                  textAlign: TextAlign.right,
                                  textDirection: TextDirection.rtl,
                                  text: TextSpan(
                                    style: QuranTextStyle.of(fontSize,
                                        night: dark),
                                    children: [
                                      TextSpan(text: text),
                                      TextSpan(
                                        text: ' ﴿$ayahNo﴾ ',
                                        style: QuranTextStyle.of(fontSize * 0.8,
                                            color: AppColors.darkBlue,
                                            night: dark),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _surah > 1
                                    ? () => _openSurah(_surah - 1)
                                    : null,
                                icon: const Icon(Icons.arrow_forward_outlined),
                                label: const Text('السورة السابقة'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _surah < 114
                                    ? () => _openSurah(_surah + 1)
                                    : null,
                                icon: const Icon(Icons.arrow_back_outlined),
                                label: const Text('السورة التالية'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Future<void> _ayahOptions(int ayahNo, String text) async {
    final db = AppDatabase();
    await db.saveReadingPosition(_surah, ayahNo);
    final bookmarked = await db.isBookmarked(_surah, ayahNo);
    final memorized = await db.memorizedRow(_surah, ayahNo) != null;
    if (!mounted) return;
    setState(() => _highlightAyah = ayahNo);
    final surahName = kSurahs[_surah - 1].nameAr;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text('سورة $surahName — آية $ayahNo',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.darkBlue)),
            ),
            ListTile(
              leading: const Icon(Icons.play_arrow_outlined),
              title: const Text('الاستماع إلى الآية'),
              subtitle: Text(
                  'بصوت ${listenReciter(_prefs.defaultReciter.value).nameAr}'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(
                  context,
                  AppRouter.player,
                  arguments: PlayerArgs(
                    reciterId: listenReciter(_prefs.defaultReciter.value).id,
                    surah: _surah,
                    startAyah: ayahNo,
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_stories_outlined),
              title: const Text('التفسير'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(
                  context,
                  AppRouter.tafsir,
                  arguments: MushafArgs(surah: _surah, ayah: ayahNo),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('نسخ الآية'),
              onTap: () async {
                await Clipboard.setData(ClipboardData(
                    text: '$text\nسورة $surahName — آية $ayahNo'));
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم نسخ الآية')));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('مشاركة الآية'),
              onTap: () async {
                Navigator.pop(ctx);
                await SharePlus.instance.share(ShareParams(
                    text: '$text\nسورة $surahName — آية $ayahNo\nتطبيق تجويد'));
              },
            ),
            ListTile(
              leading: Icon(bookmarked
                  ? Icons.bookmark_outlined
                  : Icons.bookmark_border_outlined),
              title:
                  Text(bookmarked ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة'),
              onTap: () async {
                final now = await db.toggleBookmark(_surah, ayahNo);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(now
                          ? 'أُضيفت الآية إلى المفضلة'
                          : 'أُزيلت الآية من المفضلة')));
                }
              },
            ),
            ListTile(
              leading: Icon(memorized
                  ? Icons.check_circle_outlined
                  : Icons.school_outlined),
              title: Text(memorized
                  ? 'إلغاء تعليمها محفوظة'
                  : 'تعليمها محفوظة وجدولة مراجعتها'),
              onTap: () async {
                if (memorized) {
                  await db.removeMemorized(_surah, ayahNo);
                } else {
                  await db.setMemorized(
                    _surah,
                    ayahNo,
                    status: 'memorized',
                    box: 0,
                    nextReviewMs: DateTime.now()
                        .add(const Duration(days: 1))
                        .millisecondsSinceEpoch,
                  );
                }
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(memorized
                          ? 'أُلغي تعليم الآية محفوظة'
                          : 'عُلّمت الآية محفوظة — مراجعتها الأولى غداً')));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.mic_outlined),
              title: const Text('بدء التسميع من هذه الآية'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(
                  context,
                  AppRouter.recitation,
                  arguments: RecitationArgs(
                      surah: _surah, ayahFrom: ayahNo, ayahTo: ayahNo),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
