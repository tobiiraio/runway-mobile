import 'package:audioplayers/audioplayers.dart';

class SoundService {
  static final _player = AudioPlayer();

  static Future<void> playLog() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/log_session.wav'), volume: 0.7);
    } catch (_) {}
  }
}
