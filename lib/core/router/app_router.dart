import 'package:flutter/material.dart';

import '../../features/assistant/screens/assistant_screen.dart';
import '../../features/audio_library/screens/library_screen.dart';
import '../../features/audio_library/screens/player_screen.dart';
import '../../features/downloads/screens/downloads_screen.dart';
import '../../features/memorization/screens/memorization_screen.dart';
import '../../features/more/screens/favorites_screen.dart';
import '../../features/more/screens/more_screen.dart';
import '../../features/quran_reader/screens/mushaf_screen.dart';
import '../../features/recitation/screens/recitation_setup_screen.dart';
import '../../features/search/screens/search_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/tafsir/screens/tafsir_screen.dart';
import '../../features/tajweed/screens/tajweed_encyclopedia_screen.dart';
import '../../features/wird/screens/wird_screen.dart';

/// Named routes with typed arguments.
///
/// v0.2.4 fix: v0.2.3 defined this router but never wired it into
/// MaterialApp, so all 12 pushNamed call sites threw at runtime.
/// [onGenerateRoute] is now registered in app.dart and every route
/// accepts the arguments its callers pass.
class AppRouter {
  static const home = '/';
  static const mushaf = '/mushaf';
  static const recitation = '/recitation';
  static const library = '/library';
  static const player = '/player';
  static const more = '/more';
  static const search = '/search';
  static const tafsir = '/tafsir';
  static const settings = '/settings';
  static const wird = '/wird';
  static const memorization = '/memorization';
  static const assistant = '/assistant';
  static const tajweed = '/tajweed';
  static const downloads = '/downloads';
  static const favorites = '/favorites';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    final Widget page = switch (settings.name) {
      mushaf => MushafScreen(
          initialSurah: args is MushafArgs ? args.surah : null,
          initialAyah: args is MushafArgs ? args.ayah : null,
        ),
      recitation => RecitationSetupScreen(
          initialSurah: args is RecitationArgs ? args.surah : null,
          initialFrom: args is RecitationArgs ? args.ayahFrom : null,
          initialTo: args is RecitationArgs ? args.ayahTo : null,
        ),
      library => const LibraryScreen(),
      player => args is PlayerArgs
          ? PlayerScreen.fromArgs(args)
          : const LibraryScreen(),
      more => const MoreScreen(),
      search => const SearchScreen(),
      tafsir => TafsirScreen(
          initialSurah: args is MushafArgs ? args.surah : 1,
          initialAyah: args is MushafArgs ? (args.ayah ?? 1) : 1,
        ),
      AppRouter.settings => const SettingsScreen(),
      wird => const WirdScreen(),
      memorization => const MemorizationScreen(),
      assistant => const AssistantScreen(),
      tajweed => const TajweedEncyclopediaScreen(),
      downloads => const DownloadsScreen(),
      favorites => const FavoritesScreen(),
      _ => const MoreScreen(),
    };
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}

/// Arguments for opening the Mushaf (or Tafsir) at a specific ayah.
class MushafArgs {
  const MushafArgs({required this.surah, this.ayah});
  final int surah;
  final int? ayah;
}

/// Arguments for opening recitation setup prefilled with a range.
class RecitationArgs {
  const RecitationArgs({required this.surah, this.ayahFrom, this.ayahTo});
  final int surah;
  final int? ayahFrom;
  final int? ayahTo;
}

/// Arguments for the audio player: a reciter + surah, optionally
/// starting at a specific ayah (verse-by-verse editions).
class PlayerArgs {
  const PlayerArgs({
    required this.reciterId,
    required this.surah,
    this.startAyah = 1,
  });
  final String reciterId;
  final int surah;
  final int startAyah;
}
