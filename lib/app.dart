import 'package:flutter/material.dart';

import 'core/db/app_database.dart';
import 'core/services/preferences_service.dart';
import 'core/theme/app_theme.dart';
import 'features/audio_library/screens/library_screen.dart';
import 'features/more/screens/more_screen.dart';
import 'features/quran_reader/screens/home_screen.dart';
import 'features/quran_reader/screens/mushaf_screen.dart';
import 'features/recitation/screens/recitation_setup_screen.dart';
import 'features/splash/screens/intro_screen.dart';

class TajweedApp extends StatefulWidget {
  const TajweedApp({super.key, required this.prefs, required this.db});
  final PreferencesService prefs;
  final AppDatabase db;

  @override
  State<TajweedApp> createState() => _TajweedAppState();
}

class _TajweedAppState extends State<TajweedApp> {
  int _index = 0;
  // Branded intro: plays once at startup, then the main UI takes over.
  bool _showIntro = true;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(db: widget.db, prefs: widget.prefs, onNavigate: _go),
      const MushafScreen(),
      const RecitationSetupScreen(),
      const LibraryScreen(),
      const MoreScreen(),
    ];
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: widget.prefs.themeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'تجويد | TAJWEED',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: _showIntro
              ? IntroScreen(onDone: () => setState(() => _showIntro = false))
              : Scaffold(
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
          ),
        );
      },
    );
  }

  void _go(int index) => setState(() => _index = index);
}
