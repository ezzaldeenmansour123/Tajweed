/// Arabic text helpers shared by search, the recitation diff and FTS.
///
/// Normalization is used ONLY for comparison/search. The displayed Quran
/// text always keeps its full Uthmani spelling and tashkeel untouched.
class ArabicText {
  static const _diacritics = {
    'ً',
    'ٌ',
    'ٍ',
    'َ',
    'ُ',
    'ِ',
    'ّ',
    'ْ',
    'ٰ',
    'ٓ',
    'ٔ',
    'ٕ',
    'ـ',
    'ۖ',
    'ۗ',
    'ۘ',
    'ۙ',
    'ۚ',
    'ۛ',
    'ۜ',
    '۝',
    '۞',
    '۩',
  };

  /// Removes tashkeel + tatweel for search/comparison.
  static String stripDiacritics(String text) {
    final buf = StringBuffer();
    for (final ch in text.runes) {
      final c = String.fromCharCode(ch);
      if (!_diacritics.contains(c)) buf.write(c);
    }
    return buf.toString();
  }

  /// Normalizes alef forms, teh marbuta, alef maksura and the
  /// dagger-alef so «ٱللَّه» and «الله» compare equal.
  static String normalize(String text) {
    var t = stripDiacritics(text);
    t = t
        .replaceAll('ٱ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t;
  }

  /// Splits normalized text into words for the recitation diff.
  static List<String> words(String text) {
    final n = normalize(text);
    if (n.isEmpty) return const [];
    return n.split(' ');
  }

  /// True when [a] and [b] are the same word after normalization.
  static bool sameWord(String a, String b) => normalize(a) == normalize(b);
}
