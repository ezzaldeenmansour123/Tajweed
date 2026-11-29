/// The 20 reciters (owner list, 2026-11-29).
///
/// LICENSE STATUS (verified 2026-11-29, see SOURCES.md): no surveyed
/// source grants an open, sublicensable licence to redistribute these
/// recordings. EveryAyah hosts per-ayah MP3s but publishes no licence
/// for the recordings themselves. Therefore:
/// * NO audio is bundled in the APK and NO reciter folder/URL is
///   hardcoded here — [everyAyahFolder] stays null until a per-reciter
///   rights check is done and recorded.
/// * The library UI lists the reciters and explains the status honestly.
/// * Streaming/download adapters are added per reciter only after that
///   check (Phase 3).
class Reciter {
  const Reciter({required this.id, required this.nameAr, required this.style});
  final String id; // internal id only
  final String nameAr;
  final String style; // e.g. 'مصري', 'حرمين' — general knowledge, not a claim
}

const List<Reciter> kReciters = [
  Reciter(id: 'husary', nameAr: 'محمود خليل الحصري', style: 'مصري'),
  Reciter(id: 'minshawi', nameAr: 'محمد صديق المنشاوي', style: 'مصري'),
  Reciter(id: 'abdulbasit', nameAr: 'عبد الباسط عبد الصمد', style: 'مصري'),
  Reciter(id: 'mustafa_ismail', nameAr: 'مصطفى إسماعيل', style: 'مصري'),
  Reciter(id: 'banna', nameAr: 'محمود علي البنا', style: 'مصري'),
  Reciter(id: 'rifaat', nameAr: 'محمد رفعت', style: 'مصري'),
  Reciter(id: 'sudais', nameAr: 'عبد الرحمن السديس', style: 'حرمين'),
  Reciter(id: 'shuraim', nameAr: 'سعود الشريم', style: 'حرمين'),
  Reciter(id: 'muaiqly', nameAr: 'ماهر المعيقلي', style: 'حرمين'),
  Reciter(id: 'afasy', nameAr: 'مشاري العفاسي', style: 'كويتي'),
  Reciter(id: 'faris_abbad', nameAr: 'فارس عباد', style: 'يمني'),
  Reciter(id: 'dosari', nameAr: 'ياسر الدوسري', style: 'سعودي'),
  Reciter(id: 'rifai', nameAr: 'هاني الرفاعي', style: 'سعودي'),
  Reciter(id: 'ajmi', nameAr: 'أحمد العجمي', style: 'سعودي'),
  Reciter(id: 'hudhaify', nameAr: 'علي الحذيفي', style: 'حرمين'),
  Reciter(id: 'basfar', nameAr: 'عبد الله بصفر', style: 'سعودي'),
  Reciter(id: 'abkar', nameAr: 'إدريس أبكر', style: 'سعودي'),
  Reciter(id: 'qatami', nameAr: 'ناصر القطامي', style: 'سعودي'),
  Reciter(id: 'qasim', nameAr: 'عبد المحسن القاسم', style: 'حرمين'),
  Reciter(id: 'budair', nameAr: 'صلاح البدير', style: 'حرمين'),
];
