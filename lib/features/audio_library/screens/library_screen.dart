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
              title: Text('التسجيلات تنزيل اختياري'),
              subtitle: Text(
                'لا توجد تسجيلات داخل التطبيق. قبل تضمين أي قارئ نتحقق من حقوق التسجيلات '
                'ونذكر المصدر — راجع SOURCES.md. التشغيل دون إنترنت يعمل بعد تنزيل السور.',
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
                subtitle: Text(r.style),
                trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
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
