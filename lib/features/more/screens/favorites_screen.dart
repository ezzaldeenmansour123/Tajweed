import 'package:flutter/material.dart';
import '../../../core/db/app_database.dart';
import '../../quran_reader/data/surah_metadata.dart';

/// Bookmarks + favourites (real rows from the DB).
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Map<String, Object?>> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AppDatabase().db.query('bookmarks', orderBy: 'created_at DESC');
    if (mounted) setState(() => _rows = rows);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المفضلة')),
      body: _rows.isEmpty
          ? const Center(child: Text('لا توجد علامات مرجعية بعد.\nاضغط مطولاً على آية في المصحف لإضافتها.'))
          : ListView.builder(
              itemCount: _rows.length,
              itemBuilder: (context, i) {
                final r = _rows[i];
                final surah = r['surah'] as int;
                final ayah = r['ayah'] as int;
                return ListTile(
                  leading: const Icon(Icons.bookmark_border_outlined),
                  title: Text('سورة ${kSurahs[surah - 1].nameAr} — آية $ayah'),
                  subtitle: Text((r['note'] as String?)?.isEmpty ?? true
                      ? ''
                      : (r['note'] as String)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await AppDatabase().db.delete('bookmarks',
                          where: 'id = ?', whereArgs: [r['id']]);
                      _load();
                    },
                  ),
                );
              },
            ),
    );
  }
}
