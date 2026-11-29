import 'package:flutter/material.dart';

import '../../features/audio_library/screens/library_screen.dart';
import '../../features/more/screens/more_screen.dart';
import '../../features/quran_reader/screens/mushaf_screen.dart';
import '../../features/recitation/screens/recitation_setup_screen.dart';
import '../../features/search/screens/search_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/tafsir/screens/tafsir_screen.dart';

/// Named routes. The bottom navigation (see app.dart) is the primary
/// navigation; these routes cover deep links from ayah options, wird
/// notifications and search results.
class AppRouter {
  static const home = '/';
  static const mushaf = '/mushaf';
  static const recitation = '/recitation';
  static const library = '/library';
  static const more = '/more';
  static const search = '/search';
  static const tafsir = '/tafsir';
  static const settings = '/settings';

  static Map<String, WidgetBuilder> get routes => {
    home: (_) => const _RoutePlaceholder(title: 'الرئيسية'),
    mushaf: (_) => const MushafScreen(),
    recitation: (_) => const RecitationSetupScreen(),
    library: (_) => const LibraryScreen(),
    more: (_) => const MoreScreen(),
    search: (_) => const SearchScreen(),
    tafsir: (_) => const TafsirScreen(),
    settings: (_) => const SettingsScreen(),
  };
}

class _RoutePlaceholder extends StatelessWidget {
  const _RoutePlaceholder({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(title)));
}
