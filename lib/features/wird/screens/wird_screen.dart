import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/wird_scheduler.dart';

class WirdScreen extends StatefulWidget {
  const WirdScreen({super.key});
  @override
  State<WirdScreen> createState() => _WirdScreenState();
}

class _WirdScreenState extends State<WirdScreen> {
  bool _enabled = true;
  bool _everyFiveHours = false;
  final _weekdays = {6, 7, 1, 2, 3, 4, 5}; // كل الأيام افتراضياً

  String _nextLabel() {
    final s = WirdSchedule(
      timesMinutes: const [360, 1080],
      weekdays: _weekdays,
      everyFiveHours: _everyFiveHours,
      enabled: _enabled,
    );
    final next = s.nextReminder(DateTime.now());
    if (next == null) return 'لا يوجد تذكير قادم';
    return 'التذكير القادم: ${next.day}/${next.month} الساعة '
        '${next.hour.toString().padLeft(2, '0')}:${next.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('وردي والتذكيرات')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SwitchListTile(
            title: const Text('تفعيل تذكيرات الورد'),
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
          ),
          SwitchListTile(
            title: const Text('التكرار كل خمس ساعات'),
            subtitle: const Text('بدلاً من الأوقات المحددة'),
            value: _everyFiveHours,
            onChanged: _enabled
                ? (v) => setState(() => _everyFiveHours = v)
                : null,
          ),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.notifications_outlined,
                color: AppColors.darkBlue,
              ),
              title: Text(_nextLabel()),
              subtitle: const Text(
                'ملاحظة: عمل المنبه في كل الظروف غير مضمون — قيود البطارية وإعدادات النظام قد تؤخر التذكير. '
                'سيُختبر السلوك على إصدارات Android المستهدفة في المرحلة 6.',
              ),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(
                Icons.auto_stories_outlined,
                color: AppColors.darkBlue,
              ),
              title: Text('آية اليوم'),
              subtitle: Text(
                'تظهر آية قصيرة بالتشكيل مع اسم السورة ورقم الآية عند حلول الموعد، مع إمكانية الاستماع وفتح المصحف والتفسير.',
              ),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.history_outlined, color: AppColors.darkBlue),
              title: Text('سجل الآيات السابقة'),
              subtitle: Text(
                'يُحفظ تلقائياً ويمنع تكرار الآيات بصورة متقاربة.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
