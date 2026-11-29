import '../../../core/db/app_database.dart';
import 'surah_metadata.dart';

/// Read-only access to the Quran text + metadata. All text comes from
/// quran.db (verified Tanzil/Uthmani text); this class never contains
/// ayah text itself.
class QuranRepository {
  QuranRepository(this._db);
  final AppDatabase _db;

  List<SurahInfo> get surahs => kSurahs;

  SurahInfo surah(int number) => kSurahs[number - 1];

  Future<List<Map<String, Object?>>> ayahsOfSurah(int surah) =>
      _db.ayahsOfSurah(surah);

  Future<Map<String, Object?>?> ayah(int surah, int ayah) =>
      _db.ayah(surah, ayah);

  Future<List<Map<String, Object?>>> search(String query) =>
      _db.searchAyahs(query);

  Future<void> savePosition(int surah, int ayah) =>
      _db.saveReadingPosition(surah, ayah);

  Future<Map<String, Object?>?> lastPosition() => _db.readingPosition();

  /// Juz (1-30) of an ayah, from the DB row built by tools/build_db.py.
  Future<int?> juzOf(int surah, int ayah) async {
    final row = await _db.ayah(surah, ayah);
    return row == null ? null : row['juz'] as int?;
  }
}
