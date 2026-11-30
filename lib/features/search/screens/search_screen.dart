import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';

/// Quranic search (FTS5, offline): by word, by part of an ayah, with
/// or without tashkeel (the FTS index is diacritic-stripped).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  List<Map<String, Object?>> _results = [];
  bool _searched = false;

  Future<void> _search() async {
    final q = _controller.text.trim();
    if (q.isEmpty) return;
    final db = AppDatabase();
    final results = await db.searchAyahs(q);
    setState(() {
      _results = results;
      _searched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('البحث القرآني')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'ابحث بكلمة أو جزء من آية…',
                prefixIcon: const Icon(Icons.search_outlined),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_back_outlined),
                  onPressed: _search,
                ),
              ),
              onSubmitted: (_) => _search(),
            ),
          ),
          Expanded(
            child: !_searched
                ? const Center(
                    child: Text(
                      'البحث يعمل دون إنترنت، بالتشكيل أو بدونه.',
                      style: TextStyle(color: AppColors.mutedGrey),
                    ),
                  )
                : _results.isEmpty
                ? const Center(child: Text('لا توجد نتائج مطابقة'))
                : ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (context, i) {
                      final r = _results[i];
                      return ListTile(
                        title: Text(
                          r['text'] as String,
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 17,
                            height: 1.9,
                          ),
                        ),
                        subtitle: Text('سورة ${r['surah']} • آية ${r['ayah']}'),
                        onTap: () => Navigator.pushNamed(context, '/mushaf'),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
