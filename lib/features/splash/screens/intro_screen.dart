import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Branded intro: plays the owner's logo-reveal video (assets/intro.mp4,
/// 5s, portrait) once at startup, then hands over to the main app.
///
/// The video is MANDATORY (owner decision 2026-11-30): it cannot be
/// skipped — no tap-to-skip — it plays to the end of its 5 seconds. The
/// only way past it is a genuine failure (missing asset, init error, or a
/// 10s playback timeout), which skips straight to the app so a broken
/// asset can never trap the user on a black screen. The owner's logo is
/// shown as a poster behind the video while it loads, on the same cream
/// background the video itself uses.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  late final VideoPlayerController _controller;
  bool _initialized = false;
  bool _done = false;
  Timer? _timeout;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset('assets/intro.mp4');
    // Hard cap: never hold the user here longer than 10s.
    _timeout = Timer(const Duration(seconds: 10), _finish);
    _initVideo();
  }

  // try/catch (not .catchError): the arrow form `=> _finish()` returns void,
  // which the analyzer rejects as the catchError handler's return type.
  Future<void> _initVideo() async {
    try {
      await _controller.initialize();
    } catch (_) {
      _finish();
      return;
    }
    if (!mounted || _done) return;
    setState(() => _initialized = true);
    _controller.addListener(_onTick);
    // BUG FIX (v0.2.2): play() was unawaited and unguarded — if the
    // platform player fails to start, its Future completes with an error
    // that nothing catches, killing the isolate (Android crash dialog).
    // v0.2.1 guarded pause() but NOT play(), so the app still crashed.
    try {
      await _controller.play();
    } catch (_) {
      _finish();
    }
  }

  void _onTick() {
    final value = _controller.value;
    if (value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration) {
      _finish();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _timeout?.cancel();
    _controller.removeListener(_onTick);
    // BUG FIX (v0.2.0 launch hang): pause() throws a null-check error when
    // the controller never finished initializing, and the throw happened
    // BEFORE onDone() — so a slow or failing video left the app frozen on
    // the logo forever. Pause only when initialized, never let teardown
    // block entering the app, and always hand over.
    try {
      if (_controller.value.isInitialized) {
        _controller.pause();
      }
    } catch (_) {
      // Video teardown must never block entering the app.
    }
    widget.onDone();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Cream background matching the video's own background, so the
    // letterbox bars (on taller screens) blend in. No tap-to-skip: the
    // intro is mandatory and plays to the end (owner decision).
    const bg = Color(0xFFF6F1E7);
    return Scaffold(
      backgroundColor: bg,
      body: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Poster: the owner's logo, visible while the video loads
            // (and behind it — the video's own first frames are blank).
            Padding(
              padding: const EdgeInsets.all(48),
              child: Image.asset('assets/app_icon.png'),
            ),
            if (_initialized)
              AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              ),
          ],
        ),
      ),
    );
  }
}
