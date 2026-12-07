import 'package:just_audio/just_audio.dart';

/// Audio playback for the reciters' library.
///
/// Verse-by-verse editions play as a playlist of per-ayah sources
/// (downloaded file when present, otherwise the verified stream URL),
/// so "listen to this ayah" and continuous surah playback both work.
/// Surah editions play as a single source with seeking.
class AudioPlayerService {
  final _player = AudioPlayer();
  bool get isPlaying => _player.playing;
  Stream<Duration> get position => _player.positionStream;
  Stream<Duration?> get duration => _player.durationStream;
  Stream<bool> get playing => _player.playingStream;
  Stream<int?> get currentIndex => _player.currentIndexStream;
  Stream<PlayerState> get playerState => _player.playerStateStream;
  int? get currentIndexNow => _player.currentIndex;

  Future<void> playUrl(String url) async {
    await _player.setUrl(url);
    await _player.play();
  }

  Future<void> playFile(String path) async {
    await _player.setFilePath(path);
    await _player.play();
  }

  /// Sets a playlist of sources (file paths or URLs) and starts at
  /// [initialIndex]. Sources are resolved by the caller (local file
  /// preferred over stream).
  Future<void> setPlaylist(
    List<({String source, bool isFile})> items, {
    int initialIndex = 0,
  }) async {
    final sources = items
        .map(
          (i) => i.isFile
              ? AudioSource.file(i.source)
              : AudioSource.uri(Uri.parse(i.source)),
        )
        .toList();
    await _player.setAudioSources(
      sources,
      initialIndex: initialIndex.clamp(0, sources.length - 1),
    );
  }

  Future<void> play() => _player.play();
  Future<void> pause() => _player.pause();
  Future<void> resume() => _player.play();
  Future<void> stop() => _player.stop();
  Future<void> seek(Duration position) => _player.seek(position);
  Future<void> seekToIndex(int index) =>
      _player.seek(Duration.zero, index: index);
  Future<void> next() => _player.seekToNext();
  Future<void> previous() => _player.seekToPrevious();

  /// Loop modes: off, repeat current ayah, repeat whole playlist.
  Future<void> setLoopMode(LoopMode mode) => _player.setLoopMode(mode);

  Future<void> setSpeed(double speed) =>
      _player.setSpeed(speed.clamp(0.5, 2.0));

  Future<void> dispose() => _player.dispose();
}
