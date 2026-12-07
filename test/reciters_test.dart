import 'package:flutter_test/flutter_test.dart';
import 'package:tajweed/features/audio_library/data/reciters.dart';

void main() {
  group('Reciters catalogue', () {
    test('keeps the owner list of 20 reciters', () {
      expect(kReciters.length, 20);
      expect(kReciters.map((r) => r.id).toSet().length, 20);
    });

    test('17 reciters are available from the verified source', () {
      final available = kReciters.where((r) => r.isAvailable).toList();
      expect(available.length, 17);
      expect(
          available
              .where((r) => r.kind == ReciterAudioKind.verseByVerse)
              .length,
          11);
      expect(
          available
              .where((r) => r.kind == ReciterAudioKind.surahBySurah)
              .length,
          6);
    });

    test('the three unavailable reciters are the honest ones', () {
      final unavailable =
          kReciters.where((r) => !r.isAvailable).map((r) => r.id).toSet();
      expect(unavailable, {'rifaat', 'abkar', 'qasim'});
      for (final r in kReciters.where((r) => !r.isAvailable)) {
        expect(r.availabilityLabelAr, contains('غير متاح'));
      }
    });

    test('verse URL uses the verified edition and bitrate', () {
      final husary = reciterById('husary');
      expect(husary.ayahUrl(262),
          'https://cdn.islamic.network/quran/audio/128/ar.husary/262.mp3');
      final basit = reciterById('abdulbasit');
      expect(basit.ayahUrl(1),
          'https://cdn.islamic.network/quran/audio/192/ar.abdulbasitmurattal/1.mp3');
    });

    test('surah URL uses the surah CDN pattern', () {
      final dosari = reciterById('dosari');
      expect(dosari.surahUrl(36),
          'https://cdn.islamic.network/quran/audio-surah/128/ar.yasseraldossari/36.mp3');
    });

    test('listenReciter falls back to Husary for surah-only reciters', () {
      expect(listenReciter('dosari').id, 'husary');
      expect(listenReciter('afasy').id, 'afasy');
      expect(listenReciter('rifaat').id, 'husary');
    });
  });
}
