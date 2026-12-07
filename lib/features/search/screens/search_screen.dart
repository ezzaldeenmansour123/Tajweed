import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';

/// Quranic search (FTS5, offline): by word or part of an ayah, with
/// or without tashkeel. Tapping a result opens the mushaf at that
/// exact ayah. Errors are shown, never swallowed (v0.2.4 fix).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  List<Map<String, Object?>> _results = [];
  bool _searched = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _controller.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await AppDatabase().searchAyahs(q);
      if (!mounted) return;
      setState(() {
        _results = results;
        _searched = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _searched = true;
        _error = 'تعذّر إتمام البحث: $e';
      });
    }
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
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(_error!, textAlign: TextAlign.center),
                        ),
                      )
                    : !_searched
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
                                  final surah = r['surah'] as int;
                                  final ayah = r['ayah'] as int;
                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 4),
                                    child: ListTile(
                                      title: Text(
                                        r['text'] as String,
                                        style: const TextStyle(
                                          fontFamily: 'Amiri',
                                          fontSize: 17,
                                          height: 1.9,
                                        ),
                                      ),
                                      subtitle: Text(
                                          'سورة ${kSurahs[surah - 1].nameAr} • آية $ayah'),
                                      trailing: const Icon(
                                          Icons.arrow_back_ios_new,
                                          size: 16),
                                      onTap: () => Navigator.pushNamed(
                                        context,
                                        AppRouter.mushaf,
                                        arguments: MushafArgs(
                                            surah: surah, ayah: ayah),
                                      ),
                                    ),
                                  );
                                },
                              ),
          ),
        ],
      ),
    );
  }
}
