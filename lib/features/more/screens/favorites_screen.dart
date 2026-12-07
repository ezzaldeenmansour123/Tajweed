import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';

/// Bookmarks: real rows from user.db with ayah text; tapping opens
/// the mushaf at that ayah (v0.2.4 fix — rows were not tappable).
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  Future<List<({int id, int surah, int ayah, String text, String note})>>?
      _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<({int id, int surah, int ayah, String text, String note})>>
      _load() async {
    final db = AppDatabase();
    final rows = await db.bookmarks();
    final items = <({int id, int surah, int ayah, String text, String note})>[];
    for (final r in rows) {
      final text = await db.ayahText(r['surah'] as int, r['ayah'] as int);
      items.add((
        id: r['id'] as int,
        surah: r['surah'] as int,
        ayah: r['ayah'] as int,
        text: text ?? '',
        note: (r['note'] as String?) ?? '',
      ));
    }
    return items;
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المفضلة')),
      body: FutureBuilder<
          List<({int id, int surah, int ayah, String text, String note})>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('تعذّر تحميل المفضلة: ${snap.error}'));
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'لا توجد علامات مرجعية بعد.\nاضغط على آية في المصحف واختر «إضافة إلى المفضلة».',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.mutedGrey, height: 1.8),
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final r = items[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.bookmark_outlined,
                      color: AppColors.darkBlue),
                  title: Text(
                      'سورة ${kSurahs[r.surah - 1].nameAr} — آية ${r.ayah}'),
                  subtitle: Text(
                    r.note.isEmpty ? r.text : '${r.text}\n${r.note}',
                    style: const TextStyle(
                        fontFamily: 'Amiri', fontSize: 16, height: 1.9),
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'حذف',
                    onPressed: () async {
                      await AppDatabase().deleteBookmark(r.id);
                      _refresh();
                    },
                  ),
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRouter.mushaf,
                    arguments: MushafArgs(surah: r.surah, ayah: r.ayah),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
