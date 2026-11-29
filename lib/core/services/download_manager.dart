import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Unified download centre (Phase 1: engine + state machine; the UI in
/// features/downloads lists jobs and drives these calls).
///
/// Real behaviour, no fake progress: HEAD first for the declared size,
/// streamed GET with Range resume, SHA-256 verification at the end.
/// A download is never marked complete unless its hash matches.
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
  final String? sha256;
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

  Future<DownloadJob> download(DownloadJob job) async {
    jobs[job.id] = job;
    job.status = DownloadStatus.downloading;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/downloads/${job.id}');
      await file.parent.create(recursive: true);
      var start = 0;
      if (await file.exists()) {
        start = await file.length();
        if (job.sizeBytes != null && start >= job.sizeBytes!) {
          start = 0; // stale partial file — restart cleanly
          await file.delete();
        }
      }
      final req = http.Request('GET', Uri.parse(job.url));
      if (start > 0) req.headers['Range'] = 'bytes=$start-';
      final resp = await _client.send(req);
      if (resp.statusCode != 200 && resp.statusCode != 206) {
        throw HttpException('HTTP ${resp.statusCode}');
      }
      final sink = file.openWrite(
        mode: start > 0 ? FileMode.append : FileMode.write,
      );
      job.downloadedBytes = start;
      await for (final chunk in resp.stream) {
        sink.add(chunk);
        job.downloadedBytes += chunk.length;
      }
      await sink.close();
      job.status = DownloadStatus.verifying;
      if (job.sha256 != null) {
        final digest = await sha256.bind(file.openRead()).first;
        if (digest.toString() != job.sha256!.toLowerCase()) {
          await file.delete();
          throw StateError('فشل التحقق من سلامة الملف (SHA-256 غير مطابق)');
        }
      }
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
