import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../features/audio_library/data/reciters.dart';
import '../../features/quran_reader/data/surah_metadata.dart';
import '../db/app_database.dart';
import 'download_manager.dart';

/// Offline audio downloads for the reciters' library.
///
/// Verse-by-verse editions download one MP3 per ayah into
/// `audio/{reciterId}/{surah}/{ayah}.mp3`; surah editions download one
/// file per surah. Every file goes through [DownloadManager] (Range
/// resume + SHA-256 recorded at completion), and progress is persisted
/// in the downloads table so the UI survives restarts. Downloads happen
/// only on explicit user action.
class AudioDownloadService {
  AudioDownloadService({AppDatabase? db, DownloadManager? downloads})
      : _db = db ?? AppDatabase(),
        _downloads = downloads ?? DownloadManager();

  final AppDatabase _db;
  final DownloadManager _downloads;

  final _progress = StreamController<AudioDownloadProgress>.broadcast();
  Stream<AudioDownloadProgress> get progress => _progress.stream;

  String downloadId(String reciterId, int surah) => 'audio:$reciterId:$surah';

  Future<Directory> _audioDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'audio'));
    await dir.create(recursive: true);
    return dir;
  }

  Future<File> ayahFile(String reciterId, int surah, int ayah) async {
    final dir = await _audioDir();
    return File(p.join(dir.path, reciterId, '$surah', '$ayah.mp3'));
  }

  Future<File> surahFile(String reciterId, int surah) async {
    final dir = await _audioDir();
    return File(p.join(dir.path, reciterId, 'surah-$surah.mp3'));
  }

  /// True when the whole surah is present locally for this reciter.
  Future<bool> isSurahDownloaded(Reciter reciter, int surah) async {
    final row = await _db.downloadRow(downloadId(reciter.id, surah));
    if (row == null || row['status'] != 'complete') return false;
    if (reciter.kind == ReciterAudioKind.surahBySurah) {
      return (await surahFile(reciter.id, surah)).exists();
    }
    final count = kSurahs[surah - 1].ayahCount;
    for (var a = 1; a <= count; a++) {
      if (!await (await ayahFile(reciter.id, surah, a)).exists()) return false;
    }
    return true;
  }

  /// Local path for an ayah when downloaded, else null.
  Future<String?> localAyahPath(String reciterId, int surah, int ayah) async {
    final f = await ayahFile(reciterId, surah, ayah);
    return await f.exists() ? f.path : null;
  }

  Future<String?> localSurahPath(String reciterId, int surah) async {
    final f = await surahFile(reciterId, surah);
    return await f.exists() ? f.path : null;
  }

  /// Downloads a full surah for [reciter]. Emits progress; returns true
  /// on success. Already-present files are skipped (resume-friendly).
  Future<bool> downloadSurah(Reciter reciter, int surah) async {
    if (!reciter.isAvailable) return false;
    final id = downloadId(reciter.id, surah);
    final label = '${reciter.nameAr} — سورة ${kSurahs[surah - 1].nameAr}';
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.upsertDownload({
      'id': id,
      'kind': 'audio',
      'label': label,
      'url': reciter.kind == ReciterAudioKind.surahBySurah
          ? reciter.surahUrl(surah)
          : reciter.ayahUrl(1),
      'status': 'downloading',
      'downloaded_bytes': 0,
      'updated_at': now,
    });

    try {
      if (reciter.kind == ReciterAudioKind.surahBySurah) {
        final target = await surahFile(reciter.id, surah);
        final job = await _downloads.downloadTo(
          id: '$id:file',
          label: label,
          url: reciter.surahUrl(surah),
          targetPath: target.path,
        );
        if (job.status != DownloadStatus.complete) {
          throw StateError(job.error ?? 'فشل التنزيل');
        }
        _progress.add(AudioDownloadProgress(id, 1, 1, complete: true));
      } else {
        final count = kSurahs[surah - 1].ayahCount;
        for (var a = 1; a <= count; a++) {
          final target = await ayahFile(reciter.id, surah, a);
          if (await target.exists() && await target.length() > 0) {
            _progress.add(AudioDownloadProgress(id, a, count));
            continue;
          }
          final global = await _db.globalAyahNumber(surah, a);
          if (global == null) throw StateError('رقم الآية العالمي غير معروف');
          final job = await _downloads.downloadTo(
            id: '$id:$a',
            label: label,
            url: reciter.ayahUrl(global),
            targetPath: target.path,
          );
          if (job.status != DownloadStatus.complete) {
            throw StateError('فشل تنزيل الآية $a: ${job.error}');
          }
          _progress.add(AudioDownloadProgress(id, a, count));
        }
        _progress.add(AudioDownloadProgress(id, count, count, complete: true));
      }
      await _db.upsertDownload({
        'id': id,
        'kind': 'audio',
        'label': label,
        'url': reciter.kind == ReciterAudioKind.surahBySurah
            ? reciter.surahUrl(surah)
            : reciter.ayahUrl(1),
        'status': 'complete',
        'downloaded_bytes': await _surahBytes(reciter, surah),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    } catch (e) {
      await _db.upsertDownload({
        'id': id,
        'kind': 'audio',
        'label': label,
        'url': reciter.kind == ReciterAudioKind.surahBySurah
            ? reciter.surahUrl(surah)
            : reciter.ayahUrl(1),
        'status': 'failed',
        'downloaded_bytes': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      });
      _progress.add(AudioDownloadProgress(id, 0, 0, error: e.toString()));
      return false;
    }
  }

  Future<int> _surahBytes(Reciter reciter, int surah) async {
    if (reciter.kind == ReciterAudioKind.surahBySurah) {
      final f = await surahFile(reciter.id, surah);
      return (await f.exists()) ? await f.length() : 0;
    }
    var total = 0;
    final count = kSurahs[surah - 1].ayahCount;
    for (var a = 1; a <= count; a++) {
      final f = await ayahFile(reciter.id, surah, a);
      if (await f.exists()) total += await f.length();
    }
    return total;
  }

  Future<void> deleteSurahDownload(Reciter reciter, int surah) async {
    final dir = await _audioDir();
    if (reciter.kind == ReciterAudioKind.surahBySurah) {
      final f = await surahFile(reciter.id, surah);
      if (await f.exists()) await f.delete();
    } else {
      final surahDir = Directory(p.join(dir.path, reciter.id, '$surah'));
      if (await surahDir.exists()) await surahDir.delete(recursive: true);
    }
    await _db.deleteDownload(downloadId(reciter.id, surah));
  }
}

class AudioDownloadProgress {
  const AudioDownloadProgress(
    this.downloadId,
    this.done,
    this.total, {
    this.complete = false,
    this.error,
  });
  final String downloadId;
  final int done;
  final int total;
  final bool complete;
  final String? error;
  double get fraction => total == 0 ? 0 : done / total;
}
