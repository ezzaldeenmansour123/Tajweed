import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../engine/models.dart';
import 'recitation_session_screen.dart';
import '../../quran_reader/data/surah_metadata.dart';

/// Recitation setup: surah, ayah range, mode, analysis level.
/// The analysis-level selector is honest: audio layers stay
/// "not assessed" until a verified ASR model is installed.
class RecitationSetupScreen extends StatefulWidget {
  const RecitationSetupScreen({super.key});
  @override
  State<RecitationSetupScreen> createState() => _RecitationSetupScreenState();
}

class _RecitationSetupScreenState extends State<RecitationSetupScreen> {
  int _surah = 1;
  int _from = 1;
  int _to = 7;
  SessionMode _mode = SessionMode.specificAyahs;

  @override
  Widget build(BuildContext context) {
    final info = kSurahs[_surah - 1];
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
                .map(
                  (s) => DropdownMenuItem(
                    value: s.number,
                    child: Text('سورة ${s.nameAr} (${s.ayahCount} آية)'),
                  ),
                )
                .toList(),
            onChanged: (n) => setState(() {
              _surah = n ?? 1;
              _from = 1;
              _to = kSurahs[_surah - 1].ayahCount;
            }),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: '$_from',
                  decoration: const InputDecoration(
                    labelText: 'من آية',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => _from = int.tryParse(v) ?? 1,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  initialValue: '$_to',
                  decoration: const InputDecoration(
                    labelText: 'إلى آية',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => _to = int.tryParse(v) ?? _from,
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
              title: Text('مستوى التحليل'),
              subtitle: Text(
                'في هذه المرحلة: مطابقة النص وقواعد التجويد المتوقعة من النص فقط. '
                'تحليل الصوت (الفونيم والمحاذاة) يحتاج نموذجاً موثقاً — لم يُنزَّل بعد، '
                'وتظهر طبقاته في التقرير «لم تُقيَّم» بدلاً من نتائج مخترعة.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.mic_outlined),
            label: const Text('بدء التسجيل'),
            onPressed: () {
              if (_from < 1 || _to < _from || _to > info.ayahCount) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تحقق من نطاق الآيات')),
                );
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RecitationSessionScreen(
                    surah: _surah,
                    ayahFrom: _from,
                    ayahTo: _to,
                    mode: _mode,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
