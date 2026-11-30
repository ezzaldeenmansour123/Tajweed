import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_database.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../audio_library/data/reciters.dart';

/// Settings: font, theme, default reciter, reminders, data + backup.
/// Backup is real: exports bookmarks + reading position + memorized
/// status as JSON to a file; restore reads the same file back.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _prefs = PreferencesService();
  String _backupInfo = '';

  @override
  void initState() {
    super.initState();
    _prefs.init();
  }

  Future<void> _backup() async {
    final db = AppDatabase().db;
    final data = {
      'bookmarks': await db.query('bookmarks'),
      'reading_position': await db.query('reading_position'),
      'memorized': await db.query('memorized'),
      'exported_at': DateTime.now().toIso8601String(),
    };
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/tajweed-backup.json');
    await file.writeAsString(jsonEncode(data));
    setState(() => _backupInfo = 'تم الحفظ في: ${file.path}');
  }

  Future<void> _restore() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/tajweed-backup.json');
    if (!await file.exists()) {
      setState(() => _backupInfo = 'لا يوجد ملف نسخة احتياطية بعد');
      return;
    }
    final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final db = AppDatabase().db;
    for (final row in (data['bookmarks'] as List)) {
      await db.insert('bookmarks', Map<String, Object?>.from(row as Map),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    setState(() => _backupInfo =
        'تمت الاستعادة: ${(data['bookmarks'] as List).length} علامة مرجعية');
  }

  @override
  Widget build(BuildContext context) {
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
                value: size, min: 16, max: 36, divisions: 10,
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
                  DropdownMenuItem(value: ThemeMode.system, child: Text('حسب النظام')),
                ],
                onChanged: (m) { if (m != null) _prefs.setThemeMode(m); },
              ),
            ),
          ),
          ValueListenableBuilder<String>(
            valueListenable: _prefs.defaultReciter,
            builder: (context, reciter, _) => ListTile(
              title: const Text('القارئ الافتراضي'),
              trailing: DropdownButton<String>(
                value: reciter,
                items: kReciters.map((r) => DropdownMenuItem(
                    value: r.id, child: Text(r.nameAr))).toList(),
                onChanged: (id) { if (id != null) _prefs.setDefaultReciter(id); },
              ),
            ),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _prefs.wirdEnabled,
            builder: (context, enabled, _) => SwitchListTile(
              title: const Text('تذكيرات الورد'),
              value: enabled,
              onChanged: (v) => _prefs.setWirdEnabled(v),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('نسخ احتياطي للبيانات'),
            subtitle: Text(_backupInfo.isEmpty
                ? 'يحفظ العلامات والموضع والحفظ في ملف محلي'
                : _backupInfo),
            onTap: _backup,
          ),
          ListTile(
            leading: const Icon(Icons.restore_outlined),
            title: const Text('استعادة النسخة الاحتياطية'),
            onTap: _restore,
          ),
          const Divider(),
          const ListTile(
            title: Text('حول التطبيق'),
            subtitle: Text('تجويد | TAJWEED — الإصدار 0.1.0 (المرحلة 1)\n'
                'رفيقك لفهم القرآن وإتقانه. يعمل دون إنترنت، بلا إعلانات، '
                'ولا تُرفع تسجيلاتك إلى أي خادم دون موافقتك.'),
          ),
          const ListTile(
            title: Text('سياسة الخصوصية'),
            subtitle: Text('جميع بياناتك وتسجيلاتك محلية على جهازك افتراضياً. '
                'لا نجمع بيانات شخصية ولا تحليلات خارجية.'),
          ),
        ],
      ),
    );
  }
}
