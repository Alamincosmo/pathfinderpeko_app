// lib/services/audio_service.dart

import 'package:audioplayers/audioplayers.dart';

class AudioService {
  static final AudioService instance = AudioService._internal();

  factory AudioService() {
    return instance;
  }

  AudioService._internal();

  final AudioPlayer _correctPlayer = AudioPlayer();
  final AudioPlayer _wrongPlayer = AudioPlayer();
  final AudioPlayer _transitionPlayer = AudioPlayer();

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      await _correctPlayer.setSource(AssetSource('audio/gotoNextQ.wav'));
      await _wrongPlayer.setSource(AssetSource('audio/wrongAnswer.wav'));
      await _transitionPlayer.setSource(AssetSource('audio/gotoNextQ.wav'));
      
      // Set to release mode so we can play them repeatedly quickly
      await _correctPlayer.setReleaseMode(ReleaseMode.stop);
      await _wrongPlayer.setReleaseMode(ReleaseMode.stop);
      await _transitionPlayer.setReleaseMode(ReleaseMode.stop);
      
      _isInitialized = true;
    } catch (e) {
      // Audio failed to initialize, but we shouldn't crash the app
      print('Audio init failed: $e');
    }
  }

  void playCorrect() {
    try {
      if (_isInitialized) {
        _correctPlayer.stop();
        _correctPlayer.resume();
      } else {
        _correctPlayer.play(AssetSource('audio/gotoNextQ.wav'));
        init();
      }
    } catch (_) {}
  }

  void playWrong() {
    try {
      if (_isInitialized) {
        _wrongPlayer.stop();
        _wrongPlayer.resume();
      } else {
        _wrongPlayer.play(AssetSource('audio/wrongAnswer.wav'));
        init();
      }
    } catch (_) {}
  }

  void playTransition() {
    try {
      if (_isInitialized) {
        _transitionPlayer.stop();
        _transitionPlayer.resume();
      } else {
        _transitionPlayer.play(AssetSource('audio/gotoNextQ.wav'));
        init();
      }
    } catch (_) {}
  }
}
