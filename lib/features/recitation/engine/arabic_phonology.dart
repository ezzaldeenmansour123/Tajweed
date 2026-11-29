/// Reference phonology data for the 28 Arabic letters.
///
/// STANDARD textbook classification (makhraj + sifat). This is reference
/// data for the teaching layer and for rule derivation — it is NOT a
/// claim that the app can diagnose a makhraj error from audio: audio
/// makhraj judgement is a separate, not-yet-implemented layer and is
/// reported as [notAssessed] until a validated phoneme model exists.
/// Status: يحتاج مراجعة علمية قبل الاعتماد في أي حكم.
/// Sources: standard tajweed classifications (see SOURCES.md).
class LetterPhonology {
  const LetterPhonology({
    required this.letter,
    required this.name,
    required this.makhraj,
    required this.sifat,
  });
  final String letter;
  final String name;
  final String makhraj;
  final List<String> sifat;
}

/// Makhraj groups (used by the rule engine and the teaching screens).
class Makhraj {
  static const jawf = 'الجوف';
  static const throat = 'الحلق';
  static const tongue = 'اللسان';
  static const lips = 'الشفتان';
  static const nasal = 'الخيشوم';
}

const List<LetterPhonology> kLetterPhonology = [
  LetterPhonology(
    letter: 'ا',
    name: 'الألف',
    makhraj: Makhraj.jawf,
    sifat: ['مدية', 'جهر', 'رخاوة', 'استفال', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'ب',
    name: 'الباء',
    makhraj: Makhraj.lips,
    sifat: ['جهر', 'شدة', 'استفال', 'انفتاح', 'إذلاق', 'قلقلة'],
  ),
  LetterPhonology(
    letter: 'ت',
    name: 'التاء',
    makhraj: Makhraj.tongue,
    sifat: ['همس', 'شدة', 'استفال', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'ث',
    name: 'الثاء',
    makhraj: Makhraj.tongue,
    sifat: ['همس', 'رخاوة', 'استفال', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'ج',
    name: 'الجيم',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'شدة', 'استفال', 'انفتاح', 'إصمات', 'قلقلة'],
  ),
  LetterPhonology(
    letter: 'ح',
    name: 'الحاء',
    makhraj: Makhraj.throat,
    sifat: ['همس', 'رخاوة', 'استفال', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'خ',
    name: 'الخاء',
    makhraj: Makhraj.throat,
    sifat: ['همس', 'رخاوة', 'استعلاء', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'د',
    name: 'الدال',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'شدة', 'استفال', 'انفتاح', 'إصمات', 'قلقلة'],
  ),
  LetterPhonology(
    letter: 'ذ',
    name: 'الذال',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'رخاوة', 'استفال', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'ر',
    name: 'الراء',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'توسط', 'استفال', 'انفتاح', 'إذلاق', 'انحراف', 'تكرير'],
  ),
  LetterPhonology(
    letter: 'ز',
    name: 'الزاي',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'رخاوة', 'استفال', 'انفتاح', 'إصمات', 'صفير'],
  ),
  LetterPhonology(
    letter: 'س',
    name: 'السين',
    makhraj: Makhraj.tongue,
    sifat: ['همس', 'رخاوة', 'استفال', 'انفتاح', 'إصمات', 'صفير'],
  ),
  LetterPhonology(
    letter: 'ش',
    name: 'الشين',
    makhraj: Makhraj.tongue,
    sifat: ['همس', 'رخاوة', 'استفال', 'انفتاح', 'إصمات', 'تفشٍّ'],
  ),
  LetterPhonology(
    letter: 'ص',
    name: 'الصاد',
    makhraj: Makhraj.tongue,
    sifat: ['همس', 'رخاوة', 'استعلاء', 'إطباق', 'إصمات', 'صفير'],
  ),
  LetterPhonology(
    letter: 'ض',
    name: 'الضاد',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'رخاوة', 'استعلاء', 'إطباق', 'إصمات', 'استطالة'],
  ),
  LetterPhonology(
    letter: 'ط',
    name: 'الطاء',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'شدة', 'استعلاء', 'إطباق', 'إصمات', 'قلقلة'],
  ),
  LetterPhonology(
    letter: 'ظ',
    name: 'الظاء',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'رخاوة', 'استعلاء', 'إطباق', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'ع',
    name: 'العين',
    makhraj: Makhraj.throat,
    sifat: ['جهر', 'توسط', 'استفال', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'غ',
    name: 'الغين',
    makhraj: Makhraj.throat,
    sifat: ['جهر', 'رخاوة', 'استعلاء', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'ف',
    name: 'الفاء',
    makhraj: Makhraj.lips,
    sifat: ['همس', 'رخاوة', 'استفال', 'انفتاح', 'إذلاق'],
  ),
  LetterPhonology(
    letter: 'ق',
    name: 'القاف',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'شدة', 'استعلاء', 'انفتاح', 'إصمات', 'قلقلة'],
  ),
  LetterPhonology(
    letter: 'ك',
    name: 'الكاف',
    makhraj: Makhraj.tongue,
    sifat: ['همس', 'شدة', 'استفال', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'ل',
    name: 'اللام',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'توسط', 'استفال', 'انفتاح', 'إذلاق', 'انحراف'],
  ),
  LetterPhonology(
    letter: 'م',
    name: 'الميم',
    makhraj: Makhraj.lips,
    sifat: ['جهر', 'توسط', 'استفال', 'انفتاح', 'إذلاق', 'غنة'],
  ),
  LetterPhonology(
    letter: 'ن',
    name: 'النون',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'توسط', 'استفال', 'انفتاح', 'إذلاق', 'غنة'],
  ),
  LetterPhonology(
    letter: 'ه',
    name: 'الهاء',
    makhraj: Makhraj.throat,
    sifat: ['همس', 'رخاوة', 'استفال', 'انفتاح', 'إصمات'],
  ),
  LetterPhonology(
    letter: 'و',
    name: 'الواو',
    makhraj: Makhraj.lips,
    sifat: ['جهر', 'رخاوة', 'استفال', 'انفتاح', 'إصمات', 'لين'],
  ),
  LetterPhonology(
    letter: 'ي',
    name: 'الياء',
    makhraj: Makhraj.tongue,
    sifat: ['جهر', 'رخاوة', 'استفال', 'انفتاح', 'إصمات', 'لين'],
  ),
];

/// Letters commonly confused by learners (for teaching hints only —
/// the engine never flags a confusion from waveform shape alone).
const Map<String, List<String>> kConfusableLetters = {
  'س': ['ص', 'ث'],
  'ص': ['س'],
  'ت': ['ط'],
  'د': ['ض'],
  'ذ': ['ز', 'ظ'],
  'ز': ['ذ', 'ظ'],
  'ث': ['س'],
  'ح': ['ه'],
  'ع': ['ء'],
  'ق': ['ك'],
};

LetterPhonology? phonologyOf(String letter) {
  for (final p in kLetterPhonology) {
    if (p.letter == letter) return p;
  }
  return null;
}
