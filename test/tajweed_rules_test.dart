import 'package:flutter_test/flutter_test.dart';
import 'package:tajweed/features/recitation/engine/tajweed_rules.dart';

void main() {
  final engine = TajweedRuleEngine();

  List<TajweedRuleType> rulesOf(List<String> words) =>
      engine.deriveForAyah(words).map((r) => r.rule).toList();

  group('Noon sakinah / tanween', () {
    test('izhar with a throat letter', () {
      expect(
        rulesOf(['مِنْ', 'ءَامَنَ']),
        contains(TajweedRuleType.izharHalqi),
      );
    });
    test('idgham with ghunna before yaa', () {
      expect(
        rulesOf(['مَنْ', 'يَعْمَلْ']),
        contains(TajweedRuleType.idghamWithGhunna),
      );
    });
    test('idgham without ghunna before raa', () {
      expect(
        rulesOf(['مِنْ', 'رَبِّهِمْ']),
        contains(TajweedRuleType.idghamWithoutGhunna),
      );
    });
    test('iqlab before baa', () {
      expect(rulesOf(['مِنْ', 'بَعْدِ']), contains(TajweedRuleType.iqlab));
    });
    test('ikhfa before sheen', () {
      expect(rulesOf(['مِنْ', 'شَرِّ']), contains(TajweedRuleType.ikhfaHaqiqi));
    });
  });

  group('Meem sakinah', () {
    test('ikhfa shafawi before baa', () {
      expect(
        rulesOf(['هُمْ', 'بِالْآخِرَةِ']),
        contains(TajweedRuleType.ikhfaShafawi),
      );
    });
    test('idgham shafawi before meem', () {
      expect(
        rulesOf(['لَهُمْ', 'مَا']),
        contains(TajweedRuleType.idghamShafawi),
      );
    });
    test('izhar shafawi otherwise', () {
      expect(
        rulesOf(['هُمْ', 'فِيهَا']),
        contains(TajweedRuleType.izharShafawi),
      );
    });
  });

  group('Madd', () {
    test('muttasil in the same word', () {
      expect(rulesOf(['السَّمَاءِ']), contains(TajweedRuleType.maddMuttasil));
    });
    test('munfasil across words', () {
      expect(
        rulesOf(['قَالُوا', 'ءَامَنَّا']),
        contains(TajweedRuleType.maddMunfasil),
      );
    });
    test('badal after hamza', () {
      expect(rulesOf(['ءَامَنَ']), contains(TajweedRuleType.maddBadal));
    });
    test('lazim before a mushaddad letter', () {
      expect(rulesOf(['الْحَاقَّةُ']), contains(TajweedRuleType.maddLazim));
    });
    test('natural madd has 2 harakah', () {
      final positions = engine.deriveForAyah(['قَالَ']);
      final natural = positions.where(
        (r) => r.rule == TajweedRuleType.maddTabiee,
      );
      expect(natural, isNotEmpty);
      expect(natural.first.duration, 'حركتان');
    });
  });

  group('Ghunna, qalqalah, raa', () {
    test('ghunna on shaddah noon', () {
      expect(rulesOf(['إِنَّ']), contains(TajweedRuleType.ghunna));
    });
    test('qalqalah sughra on sakinah qaaf', () {
      expect(
        rulesOf(['يَقْطَعُونَ']),
        contains(TajweedRuleType.qalqalahSughra),
      );
    });
    test('tafkhim raa with fatha', () {
      expect(rulesOf(['رَبِّ']), contains(TajweedRuleType.tafkhimRaa));
    });
    test('tarqiq raa with kasra', () {
      expect(rulesOf(['رِزْقٍ']), contains(TajweedRuleType.tarqiqRaa));
    });
  });

  test('durations follow the Shaatibiyyah way', () {
    final lazim = engine
        .deriveForAyah(['الْحَاقَّةُ'])
        .firstWhere((r) => r.rule == TajweedRuleType.maddLazim);
    expect(lazim.duration, '6 حركات');
    final muttasil = engine
        .deriveForAyah(['السَّمَاءِ'])
        .firstWhere((r) => r.rule == TajweedRuleType.maddMuttasil);
    expect(muttasil.duration, '4-5 حركات');
  });
}
