/// Tafsir library (Phase 1: catalogue + status only).
///
/// The three first-edition books are: Ibn Kathir, al-Muyassar, al-Tabari.
/// STATUS: not downloaded, not verified. No tafsir text is included in
/// Phase 1 and none is invented here. Download + licence verification
/// is Phase 2 work; candidate source to verify: AlQuranCloud tafsir
/// editions (e.g. ar.muyassar) — see SOURCES.md.
class TafsirBook {
  const TafsirBook({
    required this.id,
    required this.title,
    required this.author,
    required this.status,
  });
  final String id;
  final String title;
  final String author;
  final String status; // honest status string shown in the UI
}

const List<TafsirBook> kTafsirBooks = [
  TafsirBook(
    id: 'ibn_kathir',
    title: 'تفسير ابن كثير',
    author: 'ابن كثير',
    status: 'لم يُنزَّل بعد — بانتظار التحقق من المصدر والطبعة',
  ),
  TafsirBook(
    id: 'muyassar',
    title: 'التفسير الميسر',
    author: 'مجمع الملك فهد',
    status: 'لم يُنزَّل بعد — بانتظار التحقق من المصدر والطبعة',
  ),
  TafsirBook(
    id: 'tabari',
    title: 'تفسير الطبري',
    author: 'الطبري',
    status: 'لم يُنزَّل بعد — بانتظار التحقق من المصدر والطبعة',
  ),
];
