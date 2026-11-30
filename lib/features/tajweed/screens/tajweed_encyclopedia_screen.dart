import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/tajweed_topics.dart';

class TajweedEncyclopediaScreen extends StatelessWidget {
  const TajweedEncyclopediaScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('أحكام التجويد')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: AppColors.darkBlue),
              title: Text('مراجعة علمية'),
              subtitle: Text(
                'محتوى هذه الموسوعة ملخصات تعليمية قياسية، وتحتاج مراجعة علمية قبل الاعتماد النهائي.',
              ),
            ),
          ),
          ...kTajweedTopics.map(
            (t) => Card(
              child: ExpansionTile(
                title: Text(t.title),
                subtitle: Text(
                  t.source,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.mutedGrey,
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.definition, style: const TextStyle(height: 1.8)),
                        const SizedBox(height: 8),
                        const Text(
                          'أمثلة:',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        ...t.examples.map((e) => Text('• $e')),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.quiz_outlined),
                          label: const Text('اختبار قصير (قيد التنفيذ)'),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'الاختبارات القصيرة تأتي في المرحلة 4',
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
