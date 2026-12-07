/// Deterministic tajweed rule engine (Hafs ʿan ʿAsim, Shaatibiyyah way).
///
/// What this DOES: derive, from the verified Quran text alone, the
/// tajweed rule that applies at each position (noon/meem rules, madd
/// types with their Shaatibiyyah durations, qalqalah, ghunna, raa/laam).
/// What it does NOT do: judge whether the reciter performed the rule —
/// that needs audio evidence (phoneme alignment), which is a separate,
/// not-yet-implemented layer. A [RulePosition] is therefore an
/// *expectation*, and any performance finding built on it without audio
/// evidence must be [ConfidenceLevel.notAssessed].
///
/// Durations are in harakah counts per the Shaatibiyyah way:
/// natural 2, muttasil 4–5, munfasil 4–5, lazim 6, arid 2/4/6 (waqf),
/// badal 2, iwad 2, silah sughra 2 / kubra 4–5.
enum TajweedRuleType {
  izharHalqi,
  idghamWithGhunna,
  idghamWithoutGhunna,
  iqlab,
  ikhfaHaqiqi,
  ikhfaShafawi,
  idghamShafawi,
  izharShafawi,
  maddTabiee,
  maddMuttasil,
  maddMunfasil,
  maddBadal,
  maddLazim,
  maddArid,
  maddLeen,
  maddIwad,
  maddSilah,
  qalqalahSughra,
  qalqalahKubra,
  ghunna,
  tafkhimRaa,
  tarqiqRaa,
  tafkhimLaam,
  tarqiqLaam,
}

extension TajweedRuleTypeX on TajweedRuleType {
  String get labelAr => switch (this) {
        TajweedRuleType.izharHalqi => 'إظهار حلقي',
        TajweedRuleType.idghamWithGhunna => 'إدغام بغنة',
        TajweedRuleType.idghamWithoutGhunna => 'إدغام بغير غنة',
        TajweedRuleType.iqlab => 'إقلاب',
        TajweedRuleType.ikhfaHaqiqi => 'إخفاء حقيقي',
        TajweedRuleType.ikhfaShafawi => 'إخفاء شفوي',
        TajweedRuleType.idghamShafawi => 'إدغام شفوي',
        TajweedRuleType.izharShafawi => 'إظهار شفوي',
        TajweedRuleType.maddTabiee => 'مد طبيعي',
        TajweedRuleType.maddMuttasil => 'مد متصل',
        TajweedRuleType.maddMunfasil => 'مد منفصل',
        TajweedRuleType.maddBadal => 'مد بدل',
        TajweedRuleType.maddLazim => 'مد لازم',
        TajweedRuleType.maddArid => 'مد عارض للسكون',
        TajweedRuleType.maddLeen => 'مد لين',
        TajweedRuleType.maddIwad => 'مد عوض',
        TajweedRuleType.maddSilah => 'مد صلة',
        TajweedRuleType.qalqalahSughra => 'قلقلة صغرى',
        TajweedRuleType.qalqalahKubra => 'قلقلة كبرى',
        TajweedRuleType.ghunna => 'غنة',
        TajweedRuleType.tafkhimRaa => 'تفخيم الراء',
        TajweedRuleType.tarqiqRaa => 'ترقيق الراء',
        TajweedRuleType.tafkhimLaam => 'تفخيم لام لفظ الجلالة',
        TajweedRuleType.tarqiqLaam => 'ترقيق لام لفظ الجلالة',
      };
}

class RulePosition {
  const RulePosition({
    required this.rule,
    required this.wordIndex,
    required this.charIndex,
    required this.word,
    this.duration,
    required this.detail,
  });
  final TajweedRuleType rule;
  final int wordIndex;
  final int charIndex;
  final String word;
  final String? duration; // e.g. '4-5 حركات'
  final String detail;
}

const _throatLetters = {'ء', 'ه', 'ع', 'ح', 'غ', 'خ'};
const _idghamGhunnaLetters = {'ي', 'ن', 'م', 'و'};
const _idghamNoGhunnaLetters = {'ل', 'ر'};
const _qalqalahLetters = {'ق', 'ط', 'ب', 'ج', 'د'};
const _diacritics = {'ً', 'ٌ', 'ٍ', 'َ', 'ُ', 'ِ', 'ّ', 'ْ', 'ٰ', 'ٓ'};
const _tanween = {'ً', 'ٌ', 'ٍ'};
const _letters = 'ابتثجحخدرزسشصضطظعغفقكلمنهويءةى';

bool _isLetter(String c) => _letters.contains(c);

/// One letter of a word with its attached diacritics.
class _Phoneme {
  _Phoneme(this.letter, this.diacritics, this.index);
  final String letter;
  final Set<String> diacritics;
  final int index;
}

List<_Phoneme> _phonemes(String word) {
  final out = <_Phoneme>[];
  for (var i = 0; i < word.length; i++) {
    final c = word[i];
    if (_diacritics.contains(c)) {
      if (out.isNotEmpty) out.last.diacritics.add(c);
    } else if (_isLetter(c)) {
      out.add(_Phoneme(c, {}, i));
    }
  }
  return out;
}

String? _nextLetter(List<_Phoneme> ph, int i) =>
    i + 1 < ph.length ? ph[i + 1].letter : null;

class TajweedRuleEngine {
  /// Derives every applicable rule position from one ayah's text
  /// (full tashkeel). [words] are the ayah's words in order.
  List<RulePosition> deriveForAyah(List<String> words) {
    final out = <RulePosition>[];
    for (var w = 0; w < words.length; w++) {
      final ph = _phonemes(words[w]);
      final nextWordFirst = w + 1 < words.length
          ? _phonemes(words[w + 1]).firstOrNull?.letter
          : null;
      for (var i = 0; i < ph.length; i++) {
        final p = ph[i];
        final next = _nextLetter(ph, i);
        // --- Noon sakinah / tanween ---
        final isNoonSakinah = p.letter == 'ن' && p.diacritics.contains('ْ');
        final hasTanween = p.diacritics.any(_tanween.contains);
        if ((isNoonSakinah || hasTanween) && next != null) {
          out.add(_noonRule(w, i, words[w], next));
        }
        // Tanween / noon sakinah at word end: the following word's
        // first letter counts.
        if ((hasTanween || isNoonSakinah) &&
            next == null &&
            nextWordFirst != null) {
          out.add(_noonRule(w, i, words[w], nextWordFirst));
        }
        // --- Meem sakinah (incl. at word end -> next word's first letter) ---
        if (p.letter == 'م' && p.diacritics.contains('ْ')) {
          final following = next ?? (i == ph.length - 1 ? nextWordFirst : null);
          if (following != null) {
            if (following == 'ب') {
              out.add(
                RulePosition(
                  rule: TajweedRuleType.ikhfaShafawi,
                  wordIndex: w,
                  charIndex: p.index,
                  word: words[w],
                  duration: 'حركتان',
                  detail: 'ميم ساكنة بعدها باء — إخفاء شفوي مع غنة',
                ),
              );
            } else if (following == 'م') {
              out.add(
                RulePosition(
                  rule: TajweedRuleType.idghamShafawi,
                  wordIndex: w,
                  charIndex: p.index,
                  word: words[w],
                  duration: 'حركتان',
                  detail: 'ميم ساكنة بعدها ميم — إدغام شفوي مع غنة',
                ),
              );
            } else {
              out.add(
                RulePosition(
                  rule: TajweedRuleType.izharShafawi,
                  wordIndex: w,
                  charIndex: p.index,
                  word: words[w],
                  detail: 'ميم ساكنة — إظهار شفوي',
                ),
              );
            }
          }
        }
        // --- Shaddah noon/meem = ghunna ---
        if ((p.letter == 'ن' || p.letter == 'م') &&
            p.diacritics.contains('ّ')) {
          out.add(
            RulePosition(
              rule: TajweedRuleType.ghunna,
              wordIndex: w,
              charIndex: p.index,
              word: words[w],
              duration: 'حركتان',
              detail:
                  '${p.letter == 'ن' ? 'نون' : 'ميم'} مشددة — غنة بمقدار حركتين',
            ),
          );
        }
        // --- Qalqalah (sakinah qutb-jad letters) ---
        if (_qalqalahLetters.contains(p.letter) &&
            (p.diacritics.contains('ْ') || i == ph.length - 1)) {
          final atEnd = i == ph.length - 1 && w == words.length - 1;
          out.add(
            RulePosition(
              rule: atEnd
                  ? TajweedRuleType.qalqalahKubra
                  : TajweedRuleType.qalqalahSughra,
              wordIndex: w,
              charIndex: p.index,
              word: words[w],
              detail: atEnd
                  ? 'حرف قلقلة ساكن عند الوقف — قلقلة كبرى'
                  : 'حرف قلقلة ساكن وسط الكلمة — قلقلة صغرى',
            ),
          );
        }
        // --- Madd ---
        out.addAll(_maddRules(words, w, ph, i, next, nextWordFirst));
        // --- Raa tafkhim/tarqiq ---
        if (p.letter == 'ر') {
          out.add(_raaRule(w, p, words[w], ph, i));
        }
      }
      // --- Laam of Allah's name: needs the preceding word's last vowel.
      if (words[w].contains('ٱللَّهِ') ||
          words[w].contains('اللَّهِ') ||
          words[w].contains('ٱللَّهُ') ||
          words[w].contains('اللَّهُ') ||
          words[w].contains('ٱللَّهَ') ||
          words[w].contains('اللَّهَ')) {
        final prev = w > 0 ? _phonemes(words[w - 1]) : <_Phoneme>[];
        final prevVowel = prev.isEmpty ? null : prev.last.diacritics;
        final isTarqiq = prevVowel != null &&
            (prevVowel.contains('ِ') || prevVowel.contains('ٍ'));
        out.add(
          RulePosition(
            rule: isTarqiq
                ? TajweedRuleType.tarqiqLaam
                : TajweedRuleType.tafkhimLaam,
            wordIndex: w,
            charIndex: 0,
            word: words[w],
            detail: isTarqiq
                ? 'لام لفظ الجلالة بعد كسرة — ترقيق'
                : 'لام لفظ الجلالة بعد فتح أو ضم أو ابتداء — تفخيم',
          ),
        );
      }
    }
    return out;
  }

  RulePosition _noonRule(int w, int i, String word, String next) {
    if (_throatLetters.contains(next)) {
      return RulePosition(
        rule: TajweedRuleType.izharHalqi,
        wordIndex: w,
        charIndex: i,
        word: word,
        detail: 'نون ساكنة/تنوين بعدها حرف حلقي ($next) — إظهار',
      );
    }
    if (_idghamGhunnaLetters.contains(next)) {
      return RulePosition(
        rule: TajweedRuleType.idghamWithGhunna,
        wordIndex: w,
        charIndex: i,
        word: word,
        duration: 'حركتان',
        detail: 'نون ساكنة/تنوين بعدها $next — إدغام بغنة',
      );
    }
    if (_idghamNoGhunnaLetters.contains(next)) {
      return RulePosition(
        rule: TajweedRuleType.idghamWithoutGhunna,
        wordIndex: w,
        charIndex: i,
        word: word,
        detail: 'نون ساكنة/تنوين بعدها $next — إدغام بغير غنة',
      );
    }
    if (next == 'ب') {
      return RulePosition(
        rule: TajweedRuleType.iqlab,
        wordIndex: w,
        charIndex: i,
        word: word,
        duration: 'حركتان',
        detail: 'نون ساكنة/تنوين بعدها باء — إقلاب مع غنة',
      );
    }
    return RulePosition(
      rule: TajweedRuleType.ikhfaHaqiqi,
      wordIndex: w,
      charIndex: i,
      word: word,
      duration: 'حركتان',
      detail: 'نون ساكنة/تنوين بعدها $next — إخفاء حقيقي مع غنة',
    );
  }

  List<RulePosition> _maddRules(
    List<String> words,
    int w,
    List<_Phoneme> ph,
    int i,
    String? next,
    String? nextWordFirst,
  ) {
    final out = <RulePosition>[];
    final p = ph[i];
    // A trailing silent alif (alif al-jama'a, e.g. in قَالُوا) does not
    // count as a word-final letter for madd purposes.
    final isAtWordEnd = i == ph.length - 1 ||
        (i == ph.length - 2 &&
            ph.last.letter == 'ا' &&
            ph.last.diacritics.isEmpty);
    final isMaddLetter =
        (p.letter == 'ا' && i > 0 && ph[i - 1].diacritics.contains('َ')) ||
            (p.letter == 'و' && i > 0 && ph[i - 1].diacritics.contains('ُ')) ||
            (p.letter == 'ي' && i > 0 && ph[i - 1].diacritics.contains('ِ'));
    if (!isMaddLetter) return out;
    // Badal: hamza immediately before the madd letter.
    if (i > 0 && (ph[i - 1].letter == 'ء' || ph[i - 1].letter == 'أ')) {
      out.add(
        RulePosition(
          rule: TajweedRuleType.maddBadal,
          wordIndex: w,
          charIndex: p.index,
          word: words[w],
          duration: 'حركتان',
          detail: 'همزة قبل حرف المد — مد بدل',
        ),
      );
      return out;
    }
    // Lazim: madd letter followed by a mushaddad letter or a sakinah.
    if (next != null) {
      final np = ph[i + 1];
      if (np.diacritics.contains('ّ') || np.diacritics.contains('ْ')) {
        out.add(
          RulePosition(
            rule: TajweedRuleType.maddLazim,
            wordIndex: w,
            charIndex: p.index,
            word: words[w],
            duration: '6 حركات',
            detail: 'حرف مد بعده حرف مشدد أو ساكن سكوناً لازماً — مد لازم',
          ),
        );
        return out;
      }
      // Muttasil: hamza in the same word after the madd letter.
      if (np.letter == 'ء' || np.letter == 'أ') {
        out.add(
          RulePosition(
            rule: TajweedRuleType.maddMuttasil,
            wordIndex: w,
            charIndex: p.index,
            word: words[w],
            duration: '4-5 حركات',
            detail: 'حرف مد بعده همزة في الكلمة نفسها — مد متصل',
          ),
        );
        return out;
      }
    }
    // Munfasil: madd letter ends the word, next word starts with hamza.
    if (isAtWordEnd &&
        nextWordFirst != null &&
        (nextWordFirst == 'ء' || nextWordFirst == 'أ')) {
      out.add(
        RulePosition(
          rule: TajweedRuleType.maddMunfasil,
          wordIndex: w,
          charIndex: p.index,
          word: words[w],
          duration: '4-5 حركات',
          detail: 'حرف مد آخر الكلمة وبعده همزة أول الكلمة التالية — مد منفصل',
        ),
      );
      return out;
    }
    // Arid at waqf: madd letter is the last letter of the final word.
    if (isAtWordEnd && w == words.length - 1) {
      out.add(
        RulePosition(
          rule: TajweedRuleType.maddArid,
          wordIndex: w,
          charIndex: p.index,
          word: words[w],
          duration: '2 أو 4 أو 6 حركات',
          detail: 'حرف مد قبل الحرف الموقوف عليه — مد عارض للسكون',
        ),
      );
      return out;
    }
    out.add(
      RulePosition(
        rule: TajweedRuleType.maddTabiee,
        wordIndex: w,
        charIndex: p.index,
        word: words[w],
        duration: 'حركتان',
        detail: 'حرف مد لا همز بعده ولا سكون — مد طبيعي',
      ),
    );
    return out;
  }

  RulePosition _raaRule(
    int w,
    _Phoneme p,
    String word,
    List<_Phoneme> ph,
    int i,
  ) {
    // Raa with fatha/damma (or sakinah after fatha/damma) = tafkhim;
    // with kasra (or sakinah after kasra) = tarqiq. Sakinah preceded by
    // kasra followed by an isti'laa letter is an exception — flagged for
    // human review rather than decided here.
    if (p.diacritics.contains('َ') || p.diacritics.contains('ُ')) {
      return RulePosition(
        rule: TajweedRuleType.tafkhimRaa,
        wordIndex: w,
        charIndex: p.index,
        word: word,
        detail: 'راء مفتوحة أو مضمومة — تفخيم',
      );
    }
    if (p.diacritics.contains('ِ')) {
      return RulePosition(
        rule: TajweedRuleType.tarqiqRaa,
        wordIndex: w,
        charIndex: p.index,
        word: word,
        detail: 'راء مكسورة — ترقيق',
      );
    }
    if (p.diacritics.contains('ْ') && i > 0) {
      final prev = ph[i - 1].diacritics;
      if (prev.contains('ِ')) {
        return RulePosition(
          rule: TajweedRuleType.tarqiqRaa,
          wordIndex: w,
          charIndex: p.index,
          word: word,
          detail: 'راء ساكنة قبلها كسرة — ترقيق (راجع الاستثناءات عند الوقف)',
        );
      }
      return RulePosition(
        rule: TajweedRuleType.tafkhimRaa,
        wordIndex: w,
        charIndex: p.index,
        word: word,
        detail: 'راء ساكنة قبلها فتح أو ضم — تفخيم',
      );
    }
    return RulePosition(
      rule: TajweedRuleType.tafkhimRaa,
      wordIndex: w,
      charIndex: p.index,
      word: word,
      detail: 'راء — تفخيم افتراضياً عند عدم وضوح الحركة في النص',
    );
  }
}
