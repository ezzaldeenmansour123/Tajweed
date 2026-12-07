import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';
import '../data/tafsir_repository.dart';

class TafsirScreen extends StatefulWidget {
  const TafsirScreen({super.key, this.initialSurah = 1, this.initialAyah = 1});
  final int initialSurah;
  final int initialAyah;
  @override
  State<TafsirScreen> createState() => _TafsirScreenState();
}

class _TafsirScreenState extends State<TafsirScreen> {
  final _repo = TafsirRepository();
  final _db = AppDatabase();
  late int _surah;
  late int _ayah;
  String _bookId = 'muyassar';
  final _downloaded = <String, bool>{};
  bool _downloading = false;
  double _progress = 0;
  Future<({String? ayahText, String? tafsir})>? _content;
  @override
  void initState() {
    super.initState();
    _surah = widget.initialSurah;
    _ayah = widget.initialAyah;
    _loadDownloaded();
    _refresh();
  }

  Future<void> _loadDownloaded() async {
    for (final b in kTafsirBooks) {
      if (b.downloadable) _downloaded[b.id] = await _repo.isDownloaded(b.id);
    }
    if (mounted) setState(() {});
  }

  void _refresh() {
    _content = () async {
      final a = await _db.ayahText(_surah, _ayah);
      final t = await _repo.textFor(_bookId, _surah, _ayah);
      return (ayahText: a, tafsir: t);
    }();
  }

  TafsirBook get _book => kTafsirBooks.firstWhere((b) => b.id == _bookId);
  bool get _available => _book.bundled || (_downloaded[_bookId] ?? false);
  Future<void> _download() async {
    setState(() {
      _downloading = true;
      _progress = 0;
    });
    try {
      await _repo.downloadBook(_book, onProgress: (f) {
        if (mounted) setState(() => _progress = f);
      });
      _downloaded[_bookId] = true;
      _refresh();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text('اكتمل تنزيل ${_book.title} — يعمل الآن دون إنترنت')));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('فشل التنزيل: $e')));
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ayahCount = kSurahs[_surah - 1].ayahCount;
    return Scaffold(
        appBar: AppBar(title: const Text('التفسير')),
        body: ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
          Row(children: [
            Expanded(
                child: DropdownButtonFormField<int>(
                    value: _surah,
                    decoration: const InputDecoration(labelText: 'السورة'),
                    items: kSurahs
                        .map((s) => DropdownMenuItem(
                            value: s.number,
                            child: Text('${s.number}. ${s.nameAr}')))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _surah = v;
                        _ayah = 1;
                        _refresh();
                      });
                    })),
            const SizedBox(width: 12),
            Expanded(
                child: DropdownButtonFormField<int>(
                    value: _ayah.clamp(1, ayahCount),
                    decoration: const InputDecoration(labelText: 'الآية'),
                    items: [
                      for (var a = 1; a <= ayahCount; a++)
                        DropdownMenuItem(value: a, child: Text('$a'))
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _ayah = v;
                        _refresh();
                      });
                    })),
          ]),
          const SizedBox(height: 12),
          Wrap(
              spacing: 8,
              children: kTafsirBooks.map((b) {
                final av = b.bundled || (_downloaded[b.id] ?? false);
                return ChoiceChip(
                    label: Text(av
                        ? b.title
                        : (b.downloadable
                            ? '${b.title} (تنزيل)'
                            : '${b.title} (قريباً)')),
                    selected: _bookId == b.id,
                    onSelected: (_) => setState(() {
                          _bookId = b.id;
                          _refresh();
                        }));
              }).toList()),
          const SizedBox(height: 16),
          if (!_available)
            Card(
                child: ListTile(
                    leading: const Icon(Icons.info_outline,
                        color: AppColors.darkBlue),
                    title: Text(_book.downloadable
                        ? '${_book.title} غير منزّل بعد'
                        : '${_book.title} غير متاح من المصدر الموثق بعد'),
                    subtitle: Text(_book.downloadable
                        ? 'نزّله مرة واحدة من المصدر الموثق (${_book.source}) ليعمل دون إنترنت.'
                        : 'لا نعرض أي تفسير دون مصدر موثق. التفسير الميسر متاح الآن دون إنترنت.'),
                    trailing: _book.downloadable
                        ? (_downloading
                            ? SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                    value: _progress == 0 ? null : _progress))
                            : FilledButton(
                                onPressed: _download,
                                child: const Text('تنزيل')))
                        : null))
          else
            FutureBuilder<({String? ayahText, String? tafsir})>(
                future: _content,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done)
                    return const Center(child: CircularProgressIndicator());
                  if (snap.hasError)
                    return Text('تعذّر تحميل التفسير: ${snap.error}');
                  final ayahText = snap.data?.ayahText;
                  final tafsir = snap.data?.tafsir;
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                            color: AppColors.palePink,
                            child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(children: [
                                  Text(
                                      'سورة ${kSurahs[_surah - 1].nameAr} — الآية $_ayah',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.darkBlue)),
                                  const SizedBox(height: 8),
                                  Text(ayahText ?? '',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontFamily: 'Amiri',
                                          fontSize: 22,
                                          height: 2.0))
                                ]))),
                        const SizedBox(height: 12),
                        Card(
                            child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(_book.title,
                                          style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.darkBlue)),
                                      const SizedBox(height: 8),
                                      Text(
                                          tafsir ??
                                              'لا يوجد تفسير لهذه الآية في هذا الكتاب.',
                                          style: const TextStyle(
                                              fontSize: 16, height: 1.9)),
                                      const SizedBox(height: 12),
                                      Text(
                                          'المؤلف: ${_book.author} • المصدر: ${_book.source}',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.mutedGrey))
                                    ]))),
                        const SizedBox(height: 12),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              OutlinedButton.icon(
                                  onPressed: _ayah > 1
                                      ? () => setState(() {
                                            _ayah--;
                                            _refresh();
                                          })
                                      : null,
                                  icon:
                                      const Icon(Icons.arrow_forward_outlined),
                                  label: const Text('الآية السابقة')),
                              OutlinedButton.icon(
                                  onPressed: _ayah < ayahCount
                                      ? () => setState(() {
                                            _ayah++;
                                            _refresh();
                                          })
                                      : null,
                                  icon: const Icon(Icons.arrow_back_outlined),
                                  label: const Text('الآية التالية'))
                            ]),
                      ]);
                }),
        ]));
  }
}
