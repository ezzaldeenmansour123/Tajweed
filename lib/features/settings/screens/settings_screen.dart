import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/app_info.dart';
import '../../../core/db/app_database.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/services/wird_reminder_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../audio_library/data/reciters.dart';

/// Settings: font, theme, default reciter, reminders, data + backup.
/// Uses the shared PreferencesService singleton (v0.2.4 fix — v0.2.3
/// created a second instance here, so changes never reached the app).
/// Backup exports bookmarks, reading position, memorization, wird
/// history and recitation sessions as JSON; restore reads it back
/// with counts and error handling.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _prefs = PreferencesService();
  String _backupInfo = '';
  bool _busy = false;

  Future<File> _backupFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/tajweed-backup.json');
  }

  Future<void> _backup() async {
    setState(() => _busy = true);
    try {
      final db = AppDatabase().userDb;
      final data = {
        'app': 'tajweed',
        'version': kAppVersion,
        'exported_at': DateTime.now().toIso8601String(),
        'bookmarks': await db.query('bookmarks'),
        'reading_position': await db.query('reading_position'),
        'memorized': await db.query('memorized'),
        'wird_history': await db.query('wird_history'),
        'recitation_sessions': await db.query('recitation_sessions'),
      };
      final file = await _backupFile();
      await file.writeAsString(jsonEncode(data));
      if (!mounted) return;
      setState(() => _backupInfo =
          'تم حفظ النسخة الاحتياطية (${(data['bookmarks'] as List).length} علامة، ${(data['memorized'] as List).length} آية محفوظة، ${(data['recitation_sessions'] as List).length} جلسة)');
    } catch (e) {
      if (mounted) setState(() => _backupInfo = 'تعذّر إنشاء النسخة: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareBackup() async {
    try {
      final file = await _backupFile();
      if (!await file.exists()) {
        await _backup();
      }
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        text: 'النسخة الاحتياطية لبيانات تطبيق تجويد',
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('تعذّرت المشاركة: $e')));
      }
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    try {
      final file = await _backupFile();
      if (!await file.exists()) {
        if (mounted) {
          setState(() => _backupInfo = 'لا يوجد ملف نسخة احتياطية بعد');
        }
        return;
      }
      final data =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final db = AppDatabase().userDb;
      var bookmarks = 0, memorized = 0, sessions = 0, wird = 0;
      for (final row in (data['bookmarks'] as List? ?? [])) {
        final copy = Map<String, Object?>.from(row as Map)..remove('id');
        await db.insert('bookmarks', copy,
            conflictAlgorithm: ConflictAlgorithm.ignore);
        bookmarks++;
      }
      for (final row in (data['reading_position'] as List? ?? [])) {
        await db.insert(
            'reading_position', Map<String, Object?>.from(row as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in (data['memorized'] as List? ?? [])) {
        await db.insert('memorized', Map<String, Object?>.from(row as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
        memorized++;
      }
      for (final row in (data['wird_history'] as List? ?? [])) {
        final copy = Map<String, Object?>.from(row as Map)..remove('id');
        await db.insert('wird_history', copy,
            conflictAlgorithm: ConflictAlgorithm.ignore);
        wird++;
      }
      for (final row in (data['recitation_sessions'] as List? ?? [])) {
        final copy = Map<String, Object?>.from(row as Map)..remove('id');
        await db.insert('recitation_sessions', copy,
            conflictAlgorithm: ConflictAlgorithm.ignore);
        sessions++;
      }
      if (!mounted) return;
      setState(() => _backupInfo =
          'تمت الاستعادة: $bookmarks علامة، $memorized آية محفوظة، $sessions جلسة، $wird سجل ورد');
    } catch (e) {
      if (mounted) setState(() => _backupInfo = 'تعذّرت الاستعادة: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableReciters = kReciters.where((r) => r.isAvailable).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ValueListenableBuilder<double>(
            valueListenable: _prefs.quranFontSize,
            builder: (context, size, _) => ListTile(
              title: const Text('حجم خط المصحف'),
              subtitle: Slider(
                value: size,
                min: 16,
                max: 36,
                divisions: 10,
                label: size.toInt().toString(),
                onChanged: (v) => _prefs.setFontSize(v),
              ),
              trailing: Text('${size.toInt()}'),
            ),
          ),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: _prefs.themeMode,
            builder: (context, mode, _) => ListTile(
              title: const Text('المظهر'),
              trailing: DropdownButton<ThemeMode>(
                value: mode,
                items: const [
                  DropdownMenuItem(value: ThemeMode.light, child: Text('فاتح')),
                  DropdownMenuItem(value: ThemeMode.dark, child: Text('داكن')),
                  DropdownMenuItem(
                      value: ThemeMode.system, child: Text('حسب النظام')),
                ],
                onChanged: (m) {
                  if (m != null) _prefs.setThemeMode(m);
                },
              ),
            ),
          ),
          ValueListenableBuilder<String>(
            valueListenable: _prefs.defaultReciter,
            builder: (context, reciter, _) {
              final value = availableReciters.any((r) => r.id == reciter)
                  ? reciter
                  : 'husary';
              return ListTile(
                title: const Text('القارئ الافتراضي'),
                subtitle: const Text('يُستخدم في «الاستماع إلى الآية»'),
                trailing: DropdownButton<String>(
                  value: value,
                  items: availableReciters
                      .map((r) =>
                          DropdownMenuItem(value: r.id, child: Text(r.nameAr)))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) _prefs.setDefaultReciter(id);
                  },
                ),
              );
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _prefs.wirdEnabled,
            builder: (context, enabled, _) => SwitchListTile(
              title: const Text('تذكيرات الورد'),
              subtitle: const Text('الأوقات والأيام تُضبط من شاشة «وردي»'),
              value: enabled,
              onChanged: (v) async {
                await _prefs.setWirdEnabled(v);
                await WirdReminderService.reschedule();
              },
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('نسخ احتياطي للبيانات'),
            subtitle: Text(_backupInfo.isEmpty
                ? 'يحفظ العلامات والموضع والحفظ والجلسات في ملف محلي'
                : _backupInfo),
            trailing: _busy
                ? const SizedBox(
                    width: 22, height: 22, child: CircularProgressIndicator())
                : null,
            onTap: _busy ? null : _backup,
          ),
          ListTile(
            leading: const Icon(Icons.share_outlined),
            title: const Text('مشاركة ملف النسخة الاحتياطية'),
            subtitle: const Text('للاحتفاظ بنسخة خارج الجهاز'),
            onTap: _busy ? null : _shareBackup,
          ),
          ListTile(
            leading: const Icon(Icons.restore_outlined),
            title: const Text('استعادة النسخة الاحتياطية'),
            onTap: _busy ? null : _restore,
          ),
          const Divider(),
          const ListTile(
            title: Text('حول التطبيق'),
            subtitle: Text('تجويد | TAJWEED — الإصدار $kAppVersion\n'
                'رفيقك لفهم القرآن وإتقانه: مصحف عثماني موثق، تفسير الميسر دون إنترنت، مكتبة صوتية، حفظ ومراجعة، ورد وتذكيرات، وتسميع بتحليل محلي صادق.'),
          ),
          const ListTile(
            title: Text('سياسة الخصوصية واستخدام الشبكة'),
            subtitle: Text(
                'جميع بياناتك وتسجيلاتك محلية على جهازك؛ لا حسابات ولا إعلانات ولا تتبع ولا تحليلات خارجية. '
                'يستخدم التطبيق الإنترنت فقط عندما تطلب أنت تشغيلاً صوتياً بالبث أو تنزيل سورة أو كتاب تفسير من المصدر الموثق AlQuranCloud. '
                'لا تُرفع تسجيلات التسميع إلى أي خادم.'),
          ),
        ],
      ),
    );
  }
}
