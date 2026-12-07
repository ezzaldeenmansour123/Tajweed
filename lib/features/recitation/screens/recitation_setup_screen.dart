import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';
import '../engine/models.dart';
import 'recitation_session_screen.dart';

/// Recitation setup: surah, ayah range and mode. Random test picks a
/// real memorized ayah; mistake review picks an ayah with a confirmed
/// finding in a previous session — both say so honestly when there is
/// nothing to pick yet.
class RecitationSetupScreen extends StatefulWidget {
  const RecitationSetupScreen({
    super.key,
    this.initialSurah,
    this.initialFrom,
    this.initialTo,
  });
  final int? initialSurah;
  final int? initialFrom;
  final int? initialTo;

  @override
  State<RecitationSetupScreen> createState() => _RecitationSetupScreenState();
}

class _RecitationSetupScreenState extends State<RecitationSetupScreen> {
  late int _surah;
  late final TextEditingController _fromController;
  late final TextEditingController _toController;
  SessionMode _mode = SessionMode.specificAyahs;

  @override
  void initState() {
    super.initState();
    _surah = (widget.initialSurah ?? 1).clamp(1, 114);
    final count = kSurahs[_surah - 1].ayahCount;
    final from = (widget.initialFrom ?? 1).clamp(1, count);
    final to = (widget.initialTo ?? count).clamp(from, count);
    _fromController = TextEditingController(text: '$from');
    _toController = TextEditingController(text: '$to');
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _start() async {
    final db = AppDatabase();
    var surah = _surah;
    var from = int.tryParse(_fromController.text) ?? 1;
    var to = int.tryParse(_toController.text) ?? from;

    if (_mode == SessionMode.fullSurah) {
      from = 1;
      to = kSurahs[surah - 1].ayahCount;
    } else if (_mode == SessionMode.randomTest) {
      final memorized = await db.allMemorized();
      if (memorized.isEmpty) {
        _snack(
            'لا توجد آيات محفوظة بعد للاختبار العشوائي — علّم آيات محفوظة من المصحف أولاً');
        return;
      }
      final pick = memorized[Random().nextInt(memorized.length)];
      surah = pick['surah'] as int;
      from = to = pick['ayah'] as int;
    } else if (_mode == SessionMode.reviewMistakes) {
      final sessions = await db.recitationSessions(limit: 50);
      ({int surah, int ayah})? found;
      for (final s in sessions) {
        try {
          final report =
              jsonDecode(s['report_json'] as String) as Map<String, dynamic>;
          for (final f in (report['findings'] as List? ?? [])) {
            final finding = f as Map<String, dynamic>;
            if (finding['confidence'] == 'confirmed') {
              found = (
                surah: finding['surah'] as int,
                ayah: finding['ayah'] as int
              );
              break;
            }
          }
        } catch (_) {}
        if (found != null) break;
      }
      if (found == null) {
        _snack('لا توجد أخطاء مؤكدة في جلسات سابقة لمراجعتها');
        return;
      }
      surah = found.surah;
      from = to = found.ayah;
    }

    final count = kSurahs[surah - 1].ayahCount;
    if (from < 1 || to < from || to > count) {
      _snack('تحقق من نطاق الآيات (السورة فيها $count آية)');
      return;
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecitationSessionScreen(
          surah: surah,
          ayahFrom: from,
          ayahTo: to,
          mode: _mode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التسميع الذكي')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const Text(
            'اختر السورة ونطاق الآيات ووضع التسميع، ثم ابدأ التسجيل.',
            style: TextStyle(color: AppColors.mutedGrey),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<int>(
            value: _surah,
            decoration: const InputDecoration(
              labelText: 'السورة',
              border: OutlineInputBorder(),
            ),
            items: kSurahs
                .map((s) => DropdownMenuItem(
                      value: s.number,
                      child: Text('سورة ${s.nameAr} (${s.ayahCount} آية)'),
                    ))
                .toList(),
            onChanged: (n) => setState(() {
              _surah = n ?? 1;
              _fromController.text = '1';
              _toController.text = '${kSurahs[_surah - 1].ayahCount}';
            }),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _fromController,
                  decoration: const InputDecoration(
                    labelText: 'من آية',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _toController,
                  decoration: const InputDecoration(
                    labelText: 'إلى آية',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<SessionMode>(
            value: _mode,
            decoration: const InputDecoration(
              labelText: 'وضع التسميع',
              border: OutlineInputBorder(),
            ),
            items: SessionMode.values
                .map((m) => DropdownMenuItem(value: m, child: Text(m.labelAr)))
                .toList(),
            onChanged: (m) =>
                setState(() => _mode = m ?? SessionMode.specificAyahs),
          ),
          const SizedBox(height: 12),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: AppColors.darkBlue),
              title: Text('مستوى التحليل بصدق'),
              subtitle: Text(
                'يحلّل التطبيق جودة تسجيلك فعلياً، ويعرض قواعد التجويد المتوقعة من النص آيةً آية لتقارنها بتلاوتك، ويمكنك الاستماع إلى تسجيلك. '
                'مطابقة الكلمات المنطوقة تحتاج نموذج تعرف صوتي موثقاً غير متاح بعد، فتبقى «لم تُقيَّم» — لا نتائج مخترعة.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.mic_outlined),
            label: const Text('بدء التسجيل'),
            onPressed: _start,
          ),
        ],
      ),
    );
  }
}
