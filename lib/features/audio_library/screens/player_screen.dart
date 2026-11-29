import 'package:flutter/material.dart';

import '../../../core/services/audio_player_service.dart';
import '../../../core/theme/app_theme.dart';

/// Audio player: play/pause, seek, speed, repeat-one. The source is
/// set only from a downloaded file or a verified stream URL — the
/// screen never pretends to play audio that is not there.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.title, this.url, this.filePath});
  final String title;
  final String? url;
  final String? filePath;
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final _player = AudioPlayerService();
  double _speed = 1.0;
  bool _loop = false;
  bool _started = false;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (!_started) {
      if (widget.url != null) {
        await _player.playUrl(widget.url!);
      } else if (widget.filePath != null) {
        await _player.playFile(widget.filePath!);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لا يوجد مصدر صوتي لهذه السورة بعد')),
        );
        return;
      }
      setState(() => _started = true);
    } else if (_player.isPlaying) {
      await _player.pause();
    } else {
      await _player.resume();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.headphones_outlined,
              size: 72,
              color: AppColors.darkBlue,
            ),
            const SizedBox(height: 16),
            Text(
              widget.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(
                    _loop ? Icons.repeat_one_outlined : Icons.repeat_outlined,
                  ),
                  tooltip: 'تكرار الآية',
                  onPressed: () async {
                    setState(() => _loop = !_loop);
                    await _player.setLoopOne(_loop);
                  },
                ),
                const SizedBox(width: 16),
                IconButton.filled(
                  iconSize: 36,
                  icon: Icon(
                    _player.isPlaying
                        ? Icons.pause_outlined
                        : Icons.play_arrow_outlined,
                  ),
                  onPressed: _toggle,
                ),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.stop_outlined),
                  tooltip: 'إيقاف',
                  onPressed: () async {
                    await _player.stop();
                    setState(() => _started = false);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('السرعة'),
                const SizedBox(width: 8),
                DropdownButton<double>(
                  value: _speed,
                  items: [0.75, 1.0, 1.25, 1.5]
                      .map(
                        (s) => DropdownMenuItem(value: s, child: Text('×$s')),
                      )
                      .toList(),
                  onChanged: (s) async {
                    if (s == null) return;
                    setState(() => _speed = s);
                    await _player.setSpeed(s);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
