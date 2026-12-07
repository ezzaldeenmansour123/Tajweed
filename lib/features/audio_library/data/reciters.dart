/// The 20 reciters (owner list, 2026-11-29) with their audio source.
///
/// SOURCE (verified 2026-12-07, see SOURCES.md): AlQuranCloud public
/// API/CDN (cdn.islamic.network) — the same source family as the
/// verified Quran text edition. 17 of the 20 reciters have editions
/// there (11 verse-by-verse, 6 surah-by-surah); every URL pattern and
/// bitrate below was verified live against the CDN on 2026-12-07.
/// The recordings remain the property of their respective rights
/// holders; the app streams/downloads them through the public API for
/// personal listening and claims no redistribution rights. No audio
/// is bundled in the APK.
///
/// Three reciters (محمد رفعت، إدريس أبكر، عبد المحسن القاسم) have no
/// edition on the verified source yet — they stay listed with an
/// honest "not available from the verified source" status.
enum ReciterAudioKind { verseByVerse, surahBySurah, unavailable }

class Reciter {
  const Reciter({
    required this.id,
    required this.nameAr,
    required this.style,
    this.edition,
    this.bitrate = 128,
    this.kind = ReciterAudioKind.unavailable,
  });
  final String id;
  final String nameAr;
  final String style;

  /// AlQuranCloud edition identifier, null when unavailable.
  final String? edition;

  /// CDN bitrate folder for this edition (verified per edition).
  final int bitrate;
  final ReciterAudioKind kind;

  bool get isAvailable => edition != null;

  String get availabilityLabelAr => switch (kind) {
        ReciterAudioKind.verseByVerse =>
          'متاح — تشغيل آيةً آيةً وتنزيل للاستماع دون إنترنت',
        ReciterAudioKind.surahBySurah => 'متاح — تشغيل وتنزيل على مستوى السورة',
        ReciterAudioKind.unavailable =>
          'غير متاح من المصدر الموثق بعد — لا نستخدم مصادر غير موثقة',
      };

  /// Stream/download URL for one ayah (verse editions). [globalAyah]
  /// is the Quran-wide ayah number 1..6236.
  String ayahUrl(int globalAyah) =>
      'https://cdn.islamic.network/quran/audio/$bitrate/$edition/$globalAyah.mp3';

  /// Stream/download URL for a whole surah (surah editions).
  String surahUrl(int surah) =>
      'https://cdn.islamic.network/quran/audio-surah/$bitrate/$edition/$surah.mp3';
}

const List<Reciter> kReciters = [
  Reciter(
      id: 'husary',
      nameAr: 'محمود خليل الحصري',
      style: 'مصري',
      edition: 'ar.husary',
      bitrate: 128,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'minshawi',
      nameAr: 'محمد صديق المنشاوي',
      style: 'مصري',
      edition: 'ar.minshawi',
      bitrate: 128,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'abdulbasit',
      nameAr: 'عبد الباسط عبد الصمد',
      style: 'مصري',
      edition: 'ar.abdulbasitmurattal',
      bitrate: 192,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'mustafa_ismail',
      nameAr: 'مصطفى إسماعيل',
      style: 'مصري',
      edition: 'ar.mustafaismail',
      bitrate: 128,
      kind: ReciterAudioKind.surahBySurah),
  Reciter(
      id: 'banna',
      nameAr: 'محمود علي البنا',
      style: 'مصري',
      edition: 'ar.mahmoudalialbanna',
      bitrate: 128,
      kind: ReciterAudioKind.surahBySurah),
  Reciter(id: 'rifaat', nameAr: 'محمد رفعت', style: 'مصري'),
  Reciter(
      id: 'sudais',
      nameAr: 'عبد الرحمن السديس',
      style: 'حرمين',
      edition: 'ar.abdurrahmaansudais',
      bitrate: 192,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'shuraim',
      nameAr: 'سعود الشريم',
      style: 'حرمين',
      edition: 'ar.saoodshuraym',
      bitrate: 64,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'muaiqly',
      nameAr: 'ماهر المعيقلي',
      style: 'حرمين',
      edition: 'ar.mahermuaiqly',
      bitrate: 128,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'afasy',
      nameAr: 'مشاري العفاسي',
      style: 'كويتي',
      edition: 'ar.alafasy',
      bitrate: 128,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'faris_abbad',
      nameAr: 'فارس عباد',
      style: 'يمني',
      edition: 'ar.faresabbad',
      bitrate: 128,
      kind: ReciterAudioKind.surahBySurah),
  Reciter(
      id: 'dosari',
      nameAr: 'ياسر الدوسري',
      style: 'سعودي',
      edition: 'ar.yasseraldossari',
      bitrate: 128,
      kind: ReciterAudioKind.surahBySurah),
  Reciter(
      id: 'rifai',
      nameAr: 'هاني الرفاعي',
      style: 'سعودي',
      edition: 'ar.hanirifai',
      bitrate: 192,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'ajmi',
      nameAr: 'أحمد العجمي',
      style: 'سعودي',
      edition: 'ar.ahmedajamy',
      bitrate: 128,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'hudhaify',
      nameAr: 'علي الحذيفي',
      style: 'حرمين',
      edition: 'ar.hudhaify',
      bitrate: 128,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(
      id: 'basfar',
      nameAr: 'عبد الله بصفر',
      style: 'سعودي',
      edition: 'ar.abdullahbasfar',
      bitrate: 192,
      kind: ReciterAudioKind.verseByVerse),
  Reciter(id: 'abkar', nameAr: 'إدريس أبكر', style: 'سعودي'),
  Reciter(
      id: 'qatami',
      nameAr: 'ناصر القطامي',
      style: 'سعودي',
      edition: 'ar.nasseralqatami',
      bitrate: 128,
      kind: ReciterAudioKind.surahBySurah),
  Reciter(id: 'qasim', nameAr: 'عبد المحسن القاسم', style: 'حرمين'),
  Reciter(
      id: 'budair',
      nameAr: 'صلاح البدير',
      style: 'حرمين',
      edition: 'ar.salahalbudair',
      bitrate: 128,
      kind: ReciterAudioKind.surahBySurah),
];

Reciter reciterById(String id) =>
    kReciters.firstWhere((r) => r.id == id, orElse: () => kReciters.first);

/// The reciter used for "listen to this ayah": the user's default when
/// it supports verse-by-verse playback, otherwise Al-Husary.
Reciter listenReciter(String preferredId) {
  final preferred = reciterById(preferredId);
  if (preferred.kind == ReciterAudioKind.verseByVerse) return preferred;
  return reciterById('husary');
}
