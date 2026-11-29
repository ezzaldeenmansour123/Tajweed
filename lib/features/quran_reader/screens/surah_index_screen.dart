import 'package:flutter/material.dart';

import '../data/surah_metadata.dart';

/// Surah index: name, Meccan/Medinan, ayah count. Tapping a surah
/// returns its number to the reader.
class SurahIndexScreen extends StatelessWidget {
  const SurahIndexScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فهرس السور')),
      body: ListView.builder(
        itemCount: kSurahs.length,
        itemBuilder: (context, i) {
          final s = kSurahs[i];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFFDF0F2),
              foregroundColor: const Color(0xFF16324F),
              child: Text('${s.number}', style: const TextStyle(fontSize: 13)),
            ),
            title: Text('سورة ${s.nameAr}'),
            subtitle: Text('${s.revelation} • ${s.ayahCount} آية'),
            trailing: Text(
              s.nameEn,
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
            ),
            onTap: () => Navigator.pop(context, s.number),
          );
        },
      ),
    );
  }
}
