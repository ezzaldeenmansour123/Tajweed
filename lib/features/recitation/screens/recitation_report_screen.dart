import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../engine/models.dart';

/// Session report: summary, per-layer scores, findings with confidence,
/// improvement plan. Layers that were not assessed say so — a missing
/// assessment is never shown as a zero score.
class RecitationReportScreen extends StatelessWidget {
  const RecitationReportScreen({super.key, required this.report});
  final SessionReport report;

  Color _confidenceColor(ConfidenceLevel c) => switch (c) {
        ConfidenceLevel.confirmed => AppColors.darkBlue,
        ConfidenceLevel.probable => AppColors.probable,
        ConfidenceLevel.needsHumanReview => AppColors.mutedGrey,
        ConfidenceLevel.notAssessed => AppColors.mutedGrey,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تقرير التسميع')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('الملخص', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.darkBlue)),
                  const SizedBox(height: 8),
                  Text('السورة: ${report.surah} • الآيات ${report.ayahFrom}–${report.ayahTo}'),
                  Text('المدة: ${(report.durationMs / 1000).round()} ثانية • الوضع: ${report.mode.labelAr}'),
                  Text('أخطاء مؤكدة: ${report.confirmedErrors} • ملاحظات تحتاج مراجعة: ${report.probableNotes}'),
                  Text('طبقات لم تُقيَّم: ${report.unassessedLayers} من ${report.layerStatus.length}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text('التقييم حسب الطبقة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkBlue)),
          ...FindingLayer.values.map((layer) {
            final score = report.scores[layer] ?? -1;
            final status = report.layerStatus[layer]!;
            return ListTile(
              title: Text(layer.labelAr),
              subtitle: Text(status.labelAr),
              trailing: score < 0
                  ? const Text('—', style: TextStyle(color: AppColors.mutedGrey))
                  : Text('${score.toInt()}٪', style: const TextStyle(fontWeight: FontWeight.w700)),
            );
          }),
          const SizedBox(height: 8),
          const Text('الملاحظات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkBlue)),
          if (report.findings.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.check_circle_outlined, color: AppColors.darkBlue),
                title: Text('لا توجد ملاحظات مؤكدة في هذه الجلسة'),
                subtitle: Text('الطبقات الصوتية لم تُقيَّم بعد — نزّل نموذج التعرف الصوتي لتفعيل التحليل الصوتي.'),
              ),
            )
          else
            ...report.findings.map((f) => Card(
                  child: ListTile(
                    leading: Icon(Icons.error_outline, color: _confidenceColor(f.confidence)),
                    title: Text('${f.type} — ${f.word}'),
                    subtitle: Text('الآية ${f.ayah} • المتوقع: ${f.expected} • ما سُمع: ${f.heard}\n${f.reason}'),
                    isThreeLine: true,
                    trailing: Text(f.confidence.labelAr,
                        style: TextStyle(color: _confidenceColor(f.confidence), fontSize: 12)),
                  ),
                )),
          if (report.improvementPlan.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('خطة التحسين', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkBlue)),
            ...report.improvementPlan.map((p) => ListTile(
                  leading: const Icon(Icons.arrow_back_ios_new, size: 14),
                  title: Text(p),
                )),
          ],
          const SizedBox(height: 16),
          const Text(
            'هذا التقرير مساعد تعليمي فقط، وليس تقييماً معتمداً ولا بديلاً عن الشيخ المتقن.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.mutedGrey),
          ),
        ],
      ),
    );
  }
}
