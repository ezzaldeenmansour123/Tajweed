import 'package:flutter/material.dart';

import '../../../core/services/audio_player_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';
import '../engine/audio_quality.dart';
import '../engine/models.dart';
import '../engine/tajweed_rules.dart';

/// Session report: summary, real audio-quality verdict, per-layer
/// status (not-assessed layers say so — never a fake zero), findings
/// with confidence, the expected tajweed rule positions per ayah as a
/// teaching reference, a button to hear your own recording, and the
/// improvement plan.
class RecitationReportScreen extends StatefulWidget {
  const RecitationReportScreen({
    super.key,
    required this.report,
    this.expectedRulesByAyah = const {},
    this.ayahTexts = const {},
    this.audioPath,
    this.audioQuality,
  });
  final SessionReport report;
  final Map<int, List<RulePosition>> expectedRulesByAyah;
  final Map<int, String> ayahTexts;
  final String? audioPath;
  final AudioQuality? audioQuality;

  @override
  State<RecitationReportScreen> createState() => _RecitationReportScreenState();
}

class _RecitationReportScreenState extends State<RecitationReportScreen> {
  final _player = AudioPlayerService();
  bool _playing = false;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Color _confidenceColor(ConfidenceLevel c) => switch (c) {
        ConfidenceLevel.confirmed => AppColors.darkBlue,
        ConfidenceLevel.probable => AppColors.probable,
        ConfidenceLevel.needsHumanReview => AppColors.mutedGrey,
        ConfidenceLevel.notAssessed => AppColors.mutedGrey,
      };

  String _layerStatusText(FindingLayer layer) {
    if (layer == FindingLayer.audioQuality && widget.audioQuality != null) {
      return widget.audioQuality!.verdict.labelAr;
    }
    final status = widget.report.layerStatus[layer]!;
    return switch (status) {
      ConfidenceLevel.notAssessed => 'لم تُقيَّم في هذه الجلسة',
      ConfidenceLevel.confirmed => 'تم تقييمها',
      ConfidenceLevel.probable => 'ملاحظة تحتاج مراجعة',
      ConfidenceLevel.needsHumanReview => 'تحتاج مراجعة بشرية',
    };
  }

  Future<void> _togglePlayback() async {
    final path = widget.audioPath;
    if (path == null) return;
    try {
      if (_playing) {
        await _player.pause();
        setState(() => _playing = false);
      } else {
        await _player.playFile(path);
        setState(() => _playing = true);
        _player.playerState.listen((s) {
          if (s.processingState.name == 'completed' && mounted) {
            setState(() => _playing = false);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('تعذّر تشغيل التسجيل: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final quality = widget.audioQuality;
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
                  const Text('الملخص',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkBlue)),
                  const SizedBox(height: 8),
                  Text(
                      'سورة ${kSurahs[report.surah - 1].nameAr} • الآيات ${report.ayahFrom}–${report.ayahTo}'),
                  Text(
                      'المدة: ${(report.durationMs / 1000).round()} ثانية • الوضع: ${report.mode.labelAr}'),
                  Text(
                      'أخطاء مؤكدة: ${report.confirmedErrors} • ملاحظات تحتاج مراجعة: ${report.probableNotes}'),
                  Text(
                      'طبقات لم تُقيَّم: ${report.unassessedLayers} من ${report.layerStatus.length}'),
                  if (widget.audioPath != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      icon: Icon(_playing
                          ? Icons.pause_outlined
                          : Icons.play_arrow_outlined),
                      label: Text(
                          _playing ? 'إيقاف الاستماع' : 'الاستماع إلى تسجيلي'),
                      onPressed: _togglePlayback,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (quality != null)
            Card(
              child: ListTile(
                leading: Icon(
                  quality.verdict == AudioQualityVerdict.good
                      ? Icons.check_circle_outlined
                      : Icons.warning_amber_outlined,
                  color: AppColors.darkBlue,
                ),
                title: Text('جودة التسجيل: ${quality.verdict.labelAr}'),
                subtitle: Text(
                  'مستوى الصوت ${(quality.rms * 100).toStringAsFixed(0)}٪ • الذروة ${(quality.peak * 100).toStringAsFixed(0)}٪ • الصمت ${(quality.silenceRatio * 100).toStringAsFixed(0)}٪'
                  '${quality.reasons.isEmpty ? '' : '\n${quality.reasons.join('؛ ')}'}',
                ),
                isThreeLine: true,
              ),
            ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: AppColors.darkBlue),
              title: Text('مطابقة الكلمات: لم تُقيَّم'),
              subtitle: Text(
                  'نموذج التعرف الصوتي الموثق غير متاح بعد، فلا يقارن التطبيق كلماتك المنطوقة بالنص ولا يخترع أخطاء. قارن تسجيلك بالنص وقواعد التجويد المتوقعة أدناه، واعرض تلاوتك على شيخ متقن للحكم الدقيق.'),
            ),
          ),
          const SizedBox(height: 8),
          const Text('التقييم حسب الطبقة',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkBlue)),
          ...FindingLayer.values.map((layer) {
            final score = report.scores[layer] ?? -1;
            return ListTile(
              title: Text(layer.labelAr),
              subtitle: Text(_layerStatusText(layer)),
              trailing: score < 0
                  ? const Text('—',
                      style: TextStyle(color: AppColors.mutedGrey))
                  : Text('${score.toInt()}٪',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
            );
          }),
          const SizedBox(height: 8),
          const Text('الملاحظات',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkBlue)),
          if (report.findings.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.check_circle_outlined,
                    color: AppColors.darkBlue),
                title: Text('لا توجد ملاحظات مؤكدة في هذه الجلسة'),
                subtitle: Text(
                    'الطبقات التي لم تُقيَّم مذكورة أعلاه بصراحة — غياب الملاحظة لا يعني إتقاناً مؤكداً.'),
              ),
            )
          else
            ...report.findings.map((f) => Card(
                  child: ListTile(
                    leading: Icon(Icons.error_outline,
                        color: _confidenceColor(f.confidence)),
                    title: Text('${f.type} — ${f.word}'),
                    subtitle: Text(
                        'الآية ${f.ayah} • المتوقع: ${f.expected} • ما سُمع: ${f.heard}\n${f.reason}'),
                    isThreeLine: true,
                    trailing: Text(f.confidence.labelAr,
                        style: TextStyle(
                            color: _confidenceColor(f.confidence),
                            fontSize: 12)),
                  ),
                )),
          if (widget.expectedRulesByAyah.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('قواعد التجويد المتوقعة من النص (مرجع تعليمي)',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkBlue)),
            const Text(
              'هذه مواضع الأحكام كما يقتضيها النص — قارنها بتلاوتك في التسجيل. التطبيق لا يحكم على أدائك لها دون دليل صوتي موثق.',
              style: TextStyle(fontSize: 12, color: AppColors.mutedGrey),
            ),
            ...widget.expectedRulesByAyah.entries.map((entry) {
              final ayah = entry.key;
              final rules = entry.value;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('آية $ayah',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkBlue)),
                      if (widget.ayahTexts[ayah] != null) ...[
                        const SizedBox(height: 4),
                        Text(widget.ayahTexts[ayah]!,
                            style: const TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 17,
                                height: 1.9)),
                      ],
                      const SizedBox(height: 6),
                      if (rules.isEmpty)
                        const Text('لا مواضع أحكام خاصة مستخرجة في هذه الآية',
                            style: TextStyle(color: AppColors.mutedGrey))
                      else
                        ...rules.map((r) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                '• ${r.rule.labelAr}${r.duration == null ? '' : ' (${r.duration})'} — «${r.word}»: ${r.detail}',
                                style: const TextStyle(height: 1.7),
                              ),
                            )),
                    ],
                  ),
                ),
              );
            }),
          ],
          if (report.improvementPlan.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('خطة التحسين',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkBlue)),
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
