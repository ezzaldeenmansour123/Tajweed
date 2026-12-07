import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Download engine: HEAD size probe, streamed GET with Range resume,
/// SHA-256 computed for every completed file and verified against the
/// expected hash when one is known. A download is never marked
/// complete unless its bytes are on disk (and the hash matches when
/// an expected hash was supplied).
enum DownloadStatus { queued, downloading, paused, complete, failed, verifying }

class DownloadJob {
  DownloadJob({
    required this.id,
    required this.label,
    required this.url,
    this.sha256,
    this.sizeBytes,
  });
  final String id;
  final String label;
  final String url;

  /// Expected SHA-256 when known upfront; after completion this holds
  /// the computed hash of the downloaded file.
  String? sha256;
  final int? sizeBytes;
  DownloadStatus status = DownloadStatus.queued;
  int downloadedBytes = 0;
  String? error;
  String? path;
}

class DownloadManager {
  final Map<String, DownloadJob> jobs = {};
  final _client = http.Client();

  Future<int?> probeSize(String url) async {
    final resp = await _client.head(Uri.parse(url));
    if (resp.statusCode != 200) return null;
    return int.tryParse(resp.headers['content-length'] ?? '');
  }

  /// Downloads [url] into the app downloads folder (job id as filename).
  Future<DownloadJob> download(DownloadJob job) async {
    final dir = await getApplicationDocumentsDirectory();
    return downloadTo(
      id: job.id,
      label: job.label,
      url: job.url,
      targetPath: '${dir.path}/downloads/${job.id}',
      expectedSha256: job.sha256,
      sizeBytes: job.sizeBytes,
    );
  }

  /// Downloads [url] to an explicit [targetPath] with Range resume.
  Future<DownloadJob> downloadTo({
    required String id,
    required String label,
    required String url,
    required String targetPath,
    String? expectedSha256,
    int? sizeBytes,
  }) async {
    final job = DownloadJob(
      id: id,
      label: label,
      url: url,
      sha256: expectedSha256,
      sizeBytes: sizeBytes,
    );
    jobs[id] = job;
    job.status = DownloadStatus.downloading;
    try {
      final file = File(targetPath);
      await file.parent.create(recursive: true);
      var start = 0;
      if (await file.exists()) {
        start = await file.length();
        if (sizeBytes != null && start >= sizeBytes) {
          start = 0; // stale/oversized partial — restart cleanly
          await file.delete();
        }
      }
      final req = http.Request('GET', Uri.parse(url));
      if (start > 0) req.headers['Range'] = 'bytes=$start-';
      final resp = await _client.send(req);
      if (resp.statusCode != 200 && resp.statusCode != 206) {
        throw HttpException('HTTP ${resp.statusCode}');
      }
      // A 200 answer to a Range request means the server ignored the
      // range — restart the file instead of appending garbage.
      final append = start > 0 && resp.statusCode == 206;
      final sink = file.openWrite(
        mode: append ? FileMode.append : FileMode.write,
      );
      job.downloadedBytes = append ? start : 0;
      await for (final chunk in resp.stream) {
        sink.add(chunk);
        job.downloadedBytes += chunk.length;
      }
      await sink.close();
      job.status = DownloadStatus.verifying;
      final digest = await sha256.bind(file.openRead()).first;
      if (expectedSha256 != null &&
          digest.toString() != expectedSha256.toLowerCase()) {
        await file.delete();
        throw StateError('فشل التحقق من سلامة الملف (SHA-256 غير مطابق)');
      }
      job.sha256 = digest.toString();
      job.path = file.path;
      job.status = DownloadStatus.complete;
    } catch (e) {
      job.status = DownloadStatus.failed;
      job.error = e.toString();
    }
    return job;
  }

  void pause(DownloadJob job) {
    // Resume is implemented via the Range header on the next download()
    // call; pause marks the job so the UI stops driving it.
    if (job.status == DownloadStatus.downloading) {
      job.status = DownloadStatus.paused;
    }
  }
}
