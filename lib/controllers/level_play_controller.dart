// lib/controllers/level_play_controller.dart

import 'package:flutter/foundation.dart';
import '../models/level_play_models.dart';
import '../models/subject_models.dart';
import '../services/audio_service.dart';

class LevelPlayController extends ChangeNotifier {
  final LevelModel level;
  final VoidCallback? onHeartLost;
  
  List<PlayNode> _nodes = [];
  int _currentIndex = 0;
  int _hearts = 5;
  int _coinsEarned = 0;
  int _correctAnswers = 0;
  bool _isFinished = false;
  bool _isFailed = false;

  late final int _basicsCount;
  late final int _quizCount;

  LevelPlayController({
    required this.level,
    int initialHearts = 5,
    this.onHeartLost,
  }) {
    _hearts = initialHearts;
    _nodes = [...level.basics, ...level.quiz];
    _basicsCount = level.basics.length;
    _quizCount = level.quiz.length;
    AudioService.instance.init();
  }

  // Getters
  List<PlayNode> get nodes => _nodes;
  int get currentIndex => _currentIndex;
  int get totalNodes => _nodes.length;
  int get hearts => _hearts;
  int get coinsEarned => _coinsEarned;
  int get correctAnswers => _correctAnswers;
  bool get isFinished => _isFinished;
  bool get isFailed => _isFailed;
  int get basicsCount => _basicsCount;
  int get quizCount => _quizCount;
  PlayNode get currentNode => _nodes[_currentIndex];

  void syncHearts(int currentHearts) {
    if (_hearts != currentHearts) {
      _hearts = currentHearts;
      if (_hearts <= 0) {
        _isFailed = true;
      }
      notifyListeners();
    }
  }

  /// Are we currently in the Basics phase?
  bool get isInBasicsPhase => _currentIndex < _basicsCount;

  /// Progress within the current phase (basics or quiz), 0.0 to 1.0
  double get progress {
    if (isInBasicsPhase) {
      return _basicsCount == 0 ? 0 : (_currentIndex / _basicsCount);
    } else {
      final quizIndex = _currentIndex - _basicsCount;
      return _quizCount == 0 ? 0 : (quizIndex / _quizCount);
    }
  }

  /// Text like "১/৭" for current phase
  String get progressText {
    if (isInBasicsPhase) {
      return '${_currentIndex + 1}/$_basicsCount';
    } else {
      final quizIndex = _currentIndex - _basicsCount;
      return '${quizIndex + 1}/$_quizCount';
    }
  }

  void nextNode() {
    if (_currentIndex < totalNodes - 1) {
      _currentIndex++;
      notifyListeners();
    } else {
      _isFinished = true;
      notifyListeners();
    }
  }

  void previousNode() {
    if (_currentIndex > 0) {
      _currentIndex--;
      notifyListeners();
    }
  }

  void answerCorrect(int marks) {
    _coinsEarned += marks;
    _correctAnswers++;
    AudioService.instance.playCorrect();
    notifyListeners();
  }

  void answerWrong(int penalty) {
    _coinsEarned += penalty;
    if (_coinsEarned < 0) _coinsEarned = 0; // Prevent negative coins
    _hearts--;
    
    // Notify the screen to deduct from real-time database
    onHeartLost?.call();
    
    AudioService.instance.playWrong();
    
    if (_hearts <= 0) {
      _isFailed = true;
    }
    notifyListeners();
  }

  void resetLevel() {
    _currentIndex = 0;
    _hearts = 5; // Reset to full or fetch from DB again
    _coinsEarned = 0;
    _correctAnswers = 0;
    _isFinished = false;
    _isFailed = false;
    notifyListeners();
  }
}
