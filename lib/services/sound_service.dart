import 'package:audioplayers/audioplayers.dart';

/// A simple service to play UI sound effects (tap sounds, etc.)
class SoundService {
  static final SoundService _instance = SoundService._internal();
  factory SoundService() => _instance;
  SoundService._internal();

  final AudioPlayer _player = AudioPlayer();

  /// Play the button tap sound
  Future<void> playTap() async {
    try {
      await _player.play(AssetSource('images/wav1.wav'));
    } catch (e) {
      // Silently fail if sound can't play - don't break the UI
      print('SoundService: Could not play tap sound: $e');
    }
  }

  void dispose() {
    _player.dispose();
  }
}
