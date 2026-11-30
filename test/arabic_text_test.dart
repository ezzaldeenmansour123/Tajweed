import 'package:flutter_test/flutter_test.dart';
import 'package:tajweed/core/utils/arabic_text.dart';

void main() {
  test('stripDiacritics removes tashkeel only', () {
    expect(ArabicText.stripDiacritics('الْحَمْدُ'), 'الحمد');
    expect(ArabicText.stripDiacritics('بِسْمِ'), 'بسم');
  });

  test('normalize unifies alef forms and teh marbuta', () {
    expect(ArabicText.normalize('أحمد'), 'احمد');
    expect(ArabicText.normalize('ٱللَّه'), 'الله');
    expect(ArabicText.normalize('مدرسة'), 'مدرسه');
  });

  test('sameWord ignores tashkeel', () {
    expect(ArabicText.sameWord('الْحَمْدُ', 'الحمد'), isTrue);
    expect(ArabicText.sameWord('الله', 'رب'), isFalse);
  });

  test('words splits normalized text', () {
    expect(ArabicText.words('بسم الله الرحمن'), ['بسم', 'الله', 'الرحمن']);
    expect(ArabicText.words(''), isEmpty);
  });
}
