import 'package:just_audio/just_audio.dart';

/// Audio playback for the reciters' library (Phase 1: real just_audio
/// player; the catalogue itself is a download-on-demand list — no audio
/// is bundled in the APK).
class AudioPlayerService {
  final _player = AudioPlayer();
  String? currentUrl;
  bool get isPlaying => _player.playing;
  Stream<Duration> get position => _player.positionStream;
  Stream<Duration?> get duration => _player.durationStream;
  Stream<bool> get playing => _player.playingStream;

  Future<void> playUrl(String url) async {
    currentUrl = url;
    await _player.setUrl(url);
    await _player.play();
  }

  Future<void> playFile(String path) async {
    currentUrl = path;
    await _player.setFilePath(path);
    await _player.play();
  }

  Future<void> pause() => _player.pause();
  Future<void> resume() => _player.play();
  Future<void> stop() => _player.stop();

  /// Repeat a single ayah / a range: implemented with setLoopMode.
  Future<void> setLoopOne(bool loop) =>
      _player.setLoopMode(loop ? LoopMode.one : LoopMode.off);

  Future<void> setSpeed(double speed) =>
      _player.setSpeed(speed.clamp(0.5, 2.0));

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> dispose() => _player.dispose();
}
