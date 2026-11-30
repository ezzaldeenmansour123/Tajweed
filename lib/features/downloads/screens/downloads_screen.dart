import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Unified download centre (Phase 1): every downloadable package with
/// its honest status. Only packages with a verified URL + SHA-256 get
/// an enabled download button (none yet in Phase 1).
class DownloadPackage {
  const DownloadPackage({required this.title, required this.size, required this.status, required this.available});
  final String title;
  final String size;
  final String status;
  final bool available;
}

const _packages = [
  DownloadPackage(title: 'المصحف (quran.db)', size: 'مضمّن في التطبيق', status: 'مثبّت — يُبنى ويُتحقق منه في CI', available: false),
  DownloadPackage(title: 'تفسير ابن كثير', size: 'غير معروف بعد', status: 'بانتظار التحقق من المصدر والترخيص', available: false),
  DownloadPackage(title: 'التفسير الميسر', size: 'غير معروف بعد', status: 'بانتظار التحقق من المصدر والترخيص', available: false),
  DownloadPackage(title: 'تفسير الطبري', size: 'غير معروف بعد', status: 'بانتظار التحقق من المصدر والترخيص', available: false),
  DownloadPackage(title: 'نموذج التسميع الصوتي (ONNX)', size: 'غير معروف بعد', status: 'بانتظار التقييم في docs/MODEL_EVALUATION.md', available: false),
  DownloadPackage(title: 'تسجيلات القراء', size: 'غير معروف بعد', status: 'بانتظار التحقق من حقوق التسجيلات', available: false),
];

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مركز التنزيلات')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: AppColors.darkBlue),
              title: Text('تنزيل بموافقتك فقط'),
              subtitle: Text('يعرض التطبيق حجم كل ملف قبل التنزيل، مع نسبة التقدم والإيقاف المؤقت والاستكمال والتحقق من السلامة (SHA-256). لا ينزّل محتوى ضخماً دون علمك.'),
            ),
          ),
          ..._packages.map((p) => Card(
                child: ListTile(
                  title: Text(p.title),
                  subtitle: Text('${p.size}\n${p.status}'),
                  isThreeLine: true,
                  trailing: p.available
                      ? const Icon(Icons.download_outlined)
                      : const Icon(Icons.hourglass_empty_outlined, color: AppColors.mutedGrey),
                ),
              )),
        ],
      ),
    );
  }
}
