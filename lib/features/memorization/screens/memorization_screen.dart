import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/memorization_plan.dart';

class MemorizationScreen extends StatefulWidget {
  const MemorizationScreen({super.key});
  @override
  State<MemorizationScreen> createState() => _MemorizationScreenState();
}

class _MemorizationScreenState extends State<MemorizationScreen> {
  int _daily = 5;
  int _reviewMinutes = 15;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الحفظ والمراجعة')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'خطة الحفظ اليومية',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkBlue,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('مقدار الحفظ اليومي (آيات)'),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => setState(
                              () => _daily = (_daily - 1).clamp(1, 50),
                            ),
                          ),
                          Text(
                            '$_daily',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => setState(
                              () => _daily = (_daily + 1).clamp(1, 50),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('وقت المراجعة (دقيقة)'),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => setState(
                              () => _reviewMinutes = (_reviewMinutes - 5).clamp(
                                5,
                                120,
                              ),
                            ),
                          ),
                          Text(
                            '$_reviewMinutes',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => setState(
                              () => _reviewMinutes = (_reviewMinutes + 5).clamp(
                                5,
                                120,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'جدولة المراجعة: ${MemorizationPlan.intervalsDays.join(' ثم ')} يوماً بعد كل مراجعة ناجحة، وتعود إلى يوم واحد عند التعثر.',
                    style: TextStyle(color: AppColors.mutedGrey, height: 1.7),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.mic_outlined,
                color: AppColors.darkBlue,
              ),
              title: const Text('اختبار المحفوظ بالتسميع الذكي'),
              subtitle: const Text('اربط المراجعة بجلسة تسميع'),
              onTap: () => Navigator.pushNamed(context, '/recitation'),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(
                Icons.bar_chart_outlined,
                color: AppColors.darkBlue,
              ),
              title: Text('سجل الإنجاز والتقارير'),
              subtitle: Text(
                'التقارير الأسبوعية والشهرية تأتي في المرحلة 4 بعد تجميع بيانات الحفظ.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
