import 'package:flutter/material.dart';

import 'app.dart';
import 'core/db/app_database.dart';
import 'core/services/preferences_service.dart';

/// Entry point. The app is Arabic-first, RTL, offline-first.
/// No network call happens at startup: the Quran database is installed
/// from assets on first run and everything else is local.
///
/// Startup must NEVER hang silently: if the database fails to load,
/// runApp still runs and the app shows a real error screen with a retry
/// button (v0.2.0 hung forever on a blank screen when init threw before
/// runApp was reached).
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = PreferencesService();
  await prefs.init();
  AppDatabase? db;
  Object? initError;
  try {
    db = AppDatabase();
    await db.init();
  } catch (e) {
    initError = e;
  }
  runApp(TajweedApp(prefs: prefs, db: db, initError: initError));
}
