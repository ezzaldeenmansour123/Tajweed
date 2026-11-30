import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../data/tafsir_repository.dart';

class TafsirScreen extends StatelessWidget {
  const TafsirScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التفسير')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: AppColors.darkBlue),
              title: Text('مكتبة التفسير'),
              subtitle: Text(
                'تعرض هذه الشاشة نص المصدر الأصلي فقط عند توفره، مع اسم الكتاب والمؤلف وبيانات الطبعة. '
                'لا يُخلط نص المفسر مع أي شرح آلي، ولا يُنسب إليه كلام غير موجود في مصدره.'),
            ),
          ),
          ...kTafsirBooks.map((b) => Card(
                child: ListTile(
                  leading: const Icon(Icons.auto_stories_outlined, color: AppColors.darkBlue),
                  title: Text(b.title),
                  subtitle: Text('${b.author}\n${b.status}'),
                  isThreeLine: true,
                  trailing: OutlinedButton.icon(
                    icon: const Icon(Icons.download_outlined, size: 16),
                    label: const Text('تنزيل'),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text(
                          'تنزيل التفسير في المرحلة 2 بعد التحقق من المصدر والترخيص.')));
                    },
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
