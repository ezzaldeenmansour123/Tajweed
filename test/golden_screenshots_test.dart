@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tajweed/core/db/app_database.dart';
import 'package:tajweed/core/router/app_router.dart';
import 'package:tajweed/core/services/preferences_service.dart';
import 'package:tajweed/core/theme/app_theme.dart';
import 'package:tajweed/features/audio_library/data/reciters.dart';
import 'package:tajweed/features/audio_library/screens/library_screen.dart';
import 'package:tajweed/features/audio_library/screens/reciter_screen.dart';
import 'package:tajweed/features/quran_reader/screens/home_screen.dart';
import 'package:tajweed/features/quran_reader/screens/mushaf_screen.dart';
import 'package:tajweed/features/recitation/screens/recitation_setup_screen.dart';
import 'package:tajweed/features/search/screens/search_screen.dart';
import 'package:tajweed/features/settings/screens/settings_screen.dart';
import 'package:tajweed/features/tafsir/screens/tafsir_screen.dart';

/// Real code-rendered screenshots of the main screens (golden tests).
/// Tagged `golden` — excluded from CI, generated locally with
/// `flutter test --update-goldens test/golden_screenshots_test.dart`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late PreferencesService prefs;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('tajweed_golden');
    AppDatabase.testDirectoryOverride = dir.path;
    SharedPreferences.setMockInitialValues({});
    prefs = PreferencesService();
    await prefs.init();
    db = AppDatabase();
    await db.init();
    await db.saveReadingPosition(2, 255);
    await db.toggleBookmark(2, 255);
    await db.setMemorized(112, 1,
        status: 'memorized',
        box: 0,
        nextReviewMs: DateTime.now().millisecondsSinceEpoch - 1000);
    // Load the real fonts so Arabic text and Material icons render in
    // goldens (the test environment otherwise falls back to Ahem boxes).
    final loader = FontLoader('Amiri')
      ..addFont(rootBundle.load('assets/fonts/Amiri-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Amiri-Bold.ttf'));
    await loader.load();
    final iconCandidates = [
      '/home/hatch/workspace/.tools/flutter-sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ];
    for (final path in iconCandidates) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final icons = FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await icons.load();
        break;
      }
    }
  });

  Future<void> shoot(WidgetTester tester, Widget screen, String name,
      {Future<void> Function(WidgetTester)? interact}) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light.copyWith(
          textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Amiri'),
        ),
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: screen,
      ),
    );
    // Let real async work (ffi SQLite) complete outside fake-async.
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    if (interact != null) {
      await interact(tester);
      await tester
          .runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  group('golden screenshots', () {
    testWidgets('home', (tester) async {
      await shoot(
        tester,
        HomeScreen(db: db, prefs: prefs, onNavigate: (_) {}),
        '01-home',
      );
    });

    testWidgets('mushaf at 2:255', (tester) async {
      await shoot(
        tester,
        MushafScreen(prefs: prefs, initialSurah: 2, initialAyah: 255),
        '02-mushaf',
      );
    });

    testWidgets('search with results', (tester) async {
      await shoot(tester, const SearchScreen(), '03-search',
          interact: (t) async {
        await t.enterText(find.byType(TextField), 'اياك نعبد');
        await t.testTextInput.receiveAction(TextInputAction.search);
        await t.pump(const Duration(milliseconds: 600));
      });
    });

    testWidgets('tafsir 2:255', (tester) async {
      await shoot(
        tester,
        const TafsirScreen(initialSurah: 2, initialAyah: 255),
        '04-tafsir',
      );
    });

    testWidgets('audio library', (tester) async {
      await shoot(tester, const LibraryScreen(), '05-library');
    });

    testWidgets('reciter page', (tester) async {
      await shoot(
        tester,
        ReciterScreen(reciter: reciterById('husary')),
        '06-reciter',
      );
    });

    testWidgets('recitation setup', (tester) async {
      await shoot(tester, const RecitationSetupScreen(), '07-recitation');
    });

    testWidgets('settings', (tester) async {
      await shoot(tester, const SettingsScreen(), '08-settings');
    });
  });
}
