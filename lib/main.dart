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
  AppDatabase? db;
  Object? initError;
  // BUG FIX (v0.2.2): v0.2.1 only guarded db.init(). prefs.init() was
  // outside the try/catch, AND when db.init() threw, `db` was already
  // assigned (non-null) so the error screen never showed. Now ANY startup
  // failure leaves db null, so runApp always runs and the app shows the
  // real error with a retry button instead of dying.
  try {
    await prefs.init();
    final instance = AppDatabase();
    await instance.init();
    db = instance;
  } catch (e) {
    initError = e;
    db = null;
  }
  runApp(TajweedApp(prefs: prefs, db: db, initError: initError));
}
