import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/reciters.dart';
import 'reciter_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المكتبة الصوتية')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: AppColors.darkBlue),
              title: Text('التسجيلات من مصدر موثق'),
              subtitle: Text(
                '17 قارئاً متاحون للتشغيل والتنزيل من AlQuranCloud (المصدر الموثق نفسه لنص المصحف). '
                'لا توجد تسجيلات داخل التطبيق — شغّل بالبث أو نزّل السور للاستماع دون إنترنت. '
                'التسجيلات حقوق أصحابها، والتنزيل للاستماع الشخصي فقط.',
              ),
            ),
          ),
          ...kReciters.map(
            (r) => Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.palePink,
                  foregroundColor: AppColors.darkBlue,
                  child: Icon(Icons.person_outline),
                ),
                title: Text(r.nameAr),
                subtitle: Text(
                  r.isAvailable
                      ? '${r.style} • ${r.kind == ReciterAudioKind.verseByVerse ? 'آيةً آيةً' : 'سورة كاملة'}'
                      : '${r.style} • غير متاح من المصدر الموثق بعد',
                ),
                trailing: Icon(
                  r.isAvailable
                      ? Icons.arrow_back_ios_new
                      : Icons.hourglass_empty_outlined,
                  size: 16,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ReciterScreen(reciter: r)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
