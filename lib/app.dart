import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_info.dart';
import 'core/db/app_database.dart';
import 'core/router/app_router.dart';
import 'core/services/preferences_service.dart';
import 'core/theme/app_theme.dart';
import 'features/audio_library/screens/library_screen.dart';
import 'features/more/screens/more_screen.dart';
import 'features/quran_reader/screens/home_screen.dart';
import 'features/quran_reader/screens/mushaf_screen.dart';
import 'features/recitation/screens/recitation_setup_screen.dart';

/// Global navigator so notification taps can open the wird screen.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class TajweedApp extends StatefulWidget {
  const TajweedApp({super.key, required this.prefs, this.db, this.initError});
  final PreferencesService prefs;
  // Nullable: when the database fails to load at startup, the app still
  // opens and shows a real error screen with a retry button instead of
  // hanging on a blank screen (v0.2.0 bug).
  final AppDatabase? db;
  final Object? initError;

  @override
  State<TajweedApp> createState() => _TajweedAppState();
}

class _TajweedAppState extends State<TajweedApp> {
  AppDatabase? _db;
  Object? _initError;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    _db = widget.db;
    _initError = widget.initError;
  }

  /// Retry the startup load after a failure (database or preferences).
  /// A corrupt DB copy is rebuilt from the bundle by AppDatabase.init
  /// itself.
  Future<void> _retryInit() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await widget.prefs.init();
      final db = AppDatabase();
      await db.init();
      setState(() {
        _db = db;
        _initError = null;
      });
    } catch (e) {
      setState(() => _initError = e);
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = _db;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: widget.prefs.themeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          title: kAppName,
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          // v0.2.4 fix: the named-route table existed since Phase 1 but
          // was never registered, so every pushNamed threw at runtime.
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: (db == null || _initError != null)
              ? _StartupErrorScreen(
                  error: _initError,
                  retrying: _retrying,
                  onRetry: _retryInit,
                )
              : _MainScaffold(db: db, prefs: widget.prefs),
        );
      },
    );
  }
}

/// The main 5-tab shell.
class _MainScaffold extends StatefulWidget {
  const _MainScaffold({required this.db, required this.prefs});
  final AppDatabase db;
  final PreferencesService prefs;

  @override
  State<_MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<_MainScaffold> {
  int _index = 0;

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(db: widget.db, prefs: widget.prefs, onNavigate: _go),
      MushafScreen(prefs: widget.prefs),
      const RecitationSetupScreen(),
      const LibraryScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'المصحف',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic_outlined),
            selectedIcon: Icon(Icons.mic),
            label: 'التسميع',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_books_outlined),
            selectedIcon: Icon(Icons.library_books),
            label: 'مكتبتي',
          ),
          NavigationDestination(
            icon: Icon(Icons.more_horiz_outlined),
            selectedIcon: Icon(Icons.more_horiz),
            label: 'المزيد',
          ),
        ],
      ),
    );
  }
}

/// Shown instead of a silent blank hang when startup fails. Shows the
/// real error and lets the user retry.
class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({
    required this.error,
    required this.retrying,
    required this.onRetry,
  });
  final Object? error;
  final bool retrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'تعذّر بدء التطبيق',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                error?.toString() ?? 'خطأ غير معروف أثناء التشغيل.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: retrying ? null : onRetry,
                child: Text(
                  retrying ? 'جارٍ إعادة المحاولة…' : 'إعادة المحاولة',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
