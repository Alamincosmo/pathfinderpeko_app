// lib/screens/level_play_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/subject_models.dart';
import '../models/level_play_models.dart';
import '../controllers/level_play_controller.dart';
import '../services/audio_service.dart';
import '../widgets/game_button.dart';
import '../utils/rich_text_parser.dart';
import 'level_play/widgets/concept_slide.dart';
import 'level_play/widgets/mcq_slide.dart';
import 'level_play/widgets/drag_words_slide.dart';
import 'level_play/widgets/drag_words_dash_slide.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cached_network_image/cached_network_image.dart';
import '../services/remote_config_service.dart';
import '../services/ship_config_service.dart';
import '../logic/squad_provider.dart';
import 'level_play/level_result_screen.dart';
import '../logic/auth/auth_provider.dart';

class LevelPlayScreen extends StatefulWidget {
  final LevelModel level;

  const LevelPlayScreen({super.key, required this.level});

  @override
  State<LevelPlayScreen> createState() => _LevelPlayScreenState();
}

class _LevelPlayScreenState extends State<LevelPlayScreen> {
  late LevelPlayController _controller;
  late AuthProvider _authProvider;
  final PageController _pageController = PageController();
  late ConfettiController _confettiController;
  
  String? _currentSelection;
  bool _isChecked = false;
  bool _isCorrect = false;
  int _resetCounter = 0;
  bool _showIntro = true;
  bool _isProcessing = false;
  bool _hasFinishedHandled = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 2));
    
    // Pass real-time hearts from AuthProvider and set up sync callback
    _authProvider = context.read<AuthProvider>();
    final user = _authProvider.currentUser;
    final int startingHearts = user?.hearts ?? 5;
    
    _controller = LevelPlayController(
      level: widget.level,
      initialHearts: startingHearts,
      onHeartLost: () {
        // Sync heart deduction locally in AuthProvider
        _authProvider.deductHeartLocal();
      },
    );
    _controller.addListener(_onControllerUpdate);
    _authProvider.addListener(_onAuthUpdate);
  }

  void _onAuthUpdate() {
    final newHearts = _authProvider.currentUser?.hearts ?? 5;
    if (_controller.hearts != newHearts) {
      _controller.syncHearts(newHearts);
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _controller.removeListener(_onControllerUpdate);
    _authProvider.removeListener(_onAuthUpdate);
    _controller.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onControllerUpdate() {
    if (_controller.isFailed) {
      _showFailedDialog();
    } else if (_controller.isFinished) {
      _navigateToSuccess();
    }
  }

  void _showFailedDialog() {
    // Sync Game Over state (hearts = 0) to database immediately
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'hearts': 0,
      }).catchError((e) => debugPrint("Error saving zero hearts: $e"));
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 6), blurRadius: 0),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.heart_broken, color: Color(0xFFFF4B4B), size: 64),
              const SizedBox(height: 16),
              const Text('লেভেল ব্যর্থ!', style: TextStyle(color: Color(0xFF4B4B4B), fontFamily: 'Hind Siliguri', fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text('তোমার সব হার্ট শেষ হয়ে গেছে। আবার চেষ্টা করো।', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF777777), fontFamily: 'Hind Siliguri', fontSize: 16)),
              const SizedBox(height: 24),
              GameButton(
                text: 'ফিরে যাও',
                color: const Color(0xFFFF4B4B),
                shadowColor: const Color(0xFFE53E3E),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
              )
            ],
          ),
        ).animate().scale(curve: Curves.easeOutBack, duration: 400.ms).fade(),
      ),
    );
  }

  Future<void> _navigateToSuccess() async {
    if (_hasFinishedHandled) return;
    _hasFinishedHandled = true;
    final user = FirebaseAuth.instance.currentUser;
    final coinsEarned = _controller.coinsEarned;
    final remoteConfig = context.read<RemoteConfigService>();
    final authProvider = context.read<AuthProvider>();
    final userModel = authProvider.currentUser;
    
    // Save to Firestore Atomically
    if (user != null && coinsEarned > 0) {
      final db = FirebaseFirestore.instance;
      final userRef = db.collection('users').doc(user.uid);
      final batch = db.batch();

      // 1. Update User XP, hearts, and progression
      batch.set(userRef, {
        'totalXP': FieldValue.increment(coinsEarned),
        'weeklyXP': FieldValue.increment(coinsEarned),
        'hearts': _controller.hearts, // Save final hearts
        'completedLevels': FieldValue.arrayUnion([widget.level.id]), // Unlock next level
      }, SetOptions(merge: true));

      // Also update local Hive state
      authProvider.addCompletedLevel(widget.level.id);

      // 2. Check ship upgrade CLIENT-SIDE (0ms, no network, uses Hive-cached config)
      final shipService = context.read<ShipConfigService>();
      final oldTotalXP = userModel?.totalXP ?? 0;
      final newTotalXP = oldTotalXP + coinsEarned;
      final upgradeLevel = shipService.checkUpgrade(
        oldXP: oldTotalXP,
        newXP: newTotalXP,
      );

      // 3. Update Squad + League atomically in same batch
      if (userModel?.squadId != null && userModel!.squadId!.isNotEmpty) {
        final squadRef = db.collection('squads').doc(userModel.squadId);

        // Always update XP
        final squadUpdates = <String, dynamic>{
          'weeklyXP': FieldValue.increment(coinsEarned),
          'totalLifetimeXP': FieldValue.increment(coinsEarned),
        };
        // Ship upgrade? Add to same batch (no extra write cost!)
        if (upgradeLevel != null) {
          squadUpdates['shipLevel'] = upgradeLevel;
          if (kDebugMode) print('[LevelPlay] Ship upgraded to level $upgradeLevel!');
        }
        batch.set(squadRef, squadUpdates, SetOptions(merge: true));

        if (userModel.currentLeagueId != null && userModel.currentLeagueId!.isNotEmpty) {
          final leagueRef = db.collection('leagues').doc(userModel.currentLeagueId);
          final leagueUpdates = <String, dynamic>{
            'squads.${userModel.squadId}.weeklyXP': FieldValue.increment(coinsEarned),
            'squads.${userModel.squadId}.totalLifetimeXP': FieldValue.increment(coinsEarned),
            'updatedAt': FieldValue.serverTimestamp(),
          };
          if (upgradeLevel != null) {
            leagueUpdates['squads.${userModel.squadId}.shipLevel'] = upgradeLevel;
          }
          batch.update(leagueRef, leagueUpdates);
        }
      }

      try {
        await batch.commit();
        // After commit: refresh league once so we see competitors' updated XP
        // This is the "near real-time" race feel — updated after every level.
        if (mounted && userModel?.squadId != null) {
          final squadProvider = context.read<SquadProvider>();
          squadProvider.refreshLeagueOnce(); // fire and forget (don't await)
        }
      } catch (e) {
        debugPrint("Error updating XP: $e");
      }
    }

    widget.level.isCompleted = true;

    // Navigate to the beautiful result screen
    if (!mounted) return;
    
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => LevelResultScreen(
          coinsEarned: coinsEarned,
          pekoCoinUrl: remoteConfig.pekoCoinUrl,
          totalQuestions: _controller.quizCount,
          correctAnswers: _controller.correctAnswers,
          remainingHearts: _controller.hearts,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
    
    if (result == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  void _checkAnswer() {
    if (_isProcessing) return; // Prevent double-tap negative hearts bug
    
    final node = _controller.currentNode as QuizNode;
    bool correct = false;

    if (node is McqNode) {
      correct = _currentSelection == node.correctOptionId;
    } else if (node is DragWordsNode) {
      correct = _currentSelection == node.targetAnswer;
    } else if (node is DragWordsDashNode) {
      correct = _currentSelection == node.targetAnswer;
    }

    setState(() {
      _isProcessing = true;
      _isChecked = true;
      _isCorrect = correct;
    });

    if (correct) {
      _controller.answerCorrect(node.marksIfCorrect);
    } else {
      _controller.answerWrong(node.penaltyIfWrong);
    }
  }

  void _goToNext() {
    AudioService.instance.playTransition();
    setState(() {
      _isProcessing = false;
      _currentSelection = null;
      _isChecked = false;
      _isCorrect = false;
    });
    
    if (_controller.currentIndex < _controller.totalNodes - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
    _controller.nextNode();
  }

  void _resetSelection() {
    setState(() {
      _currentSelection = null;
      _resetCounter++;
    });
  }

  void _goToPrevious() {
    if (_controller.currentIndex > 0) {
      setState(() {
        _currentSelection = null;
        _isChecked = false;
        _isCorrect = false;
      });
      _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      _controller.previousNode();
    }
  }

  Widget _buildIntroScreen(LevelPlayController controller) {
    final basicsCount = controller.basicsCount;
    final quizCount = controller.quizCount;
    final countText = basicsCount > 0 ? '$basicsCountটি লেসন' : '$quizCountটি কুইজ';
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            // Close Button
            Positioned(
              top: 8,
              left: 12,
              child: IconButton(
                icon: const Icon(Icons.close, color: Color(0xFFAFAFAF), size: 28),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            
            // Content
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Dynamic Brain Graphic with star overlay
                    SizedBox(
                      width: 180,
                      height: 180,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Light blue circle with border
                          Container(
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFE0F2FE), // Light sky blue
                              border: Border.all(
                                color: const Color(0xFF1CB0F6), // Macaw Blue
                                width: 4,
                              ),
                            ),
                            child: const Icon(
                              Icons.psychology_rounded,
                              color: Color(0xFF1CB0F6),
                              size: 80,
                            ),
                          ),
                          // Yellow shiny star on edge
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  )
                                ],
                              ),
                              child: const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFFFC800), // Yellow star
                                size: 36,
                              ),
                            ).animate(onPlay: (controller) => controller.repeat(reverse: true))
                             .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1), duration: 1000.ms),
                          ),
                        ],
                      ),
                    ).animate().scale(curve: Curves.easeOutBack, duration: 600.ms),
                    const SizedBox(height: 32),
                    
                    // Title
                    const Text(
                      'শেখার জন্য প্রস্তুত?',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF233040),
                        fontFamily: 'Hind Siliguri',
                      ),
                    ).animate().fade(delay: 200.ms, duration: 400.ms),
                    const SizedBox(height: 16),
                    
                    // Rich Subtitle matching image text styling
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF777777),
                          fontFamily: 'Hind Siliguri',
                          height: 1.5,
                        ),
                        children: [
                          const TextSpan(text: 'আজকের '),
                          TextSpan(
                            text: countText,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF233040),
                            ),
                          ),
                          const TextSpan(text: ' তোমাকে '),
                          const TextSpan(
                            text: 'এক্সপার্ট',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF58CC02), // Feather Green
                            ),
                          ),
                          const TextSpan(text: ' হওয়ার পথে এগিয়ে দেবে!'),
                        ],
                      ),
                    ).animate().fade(delay: 350.ms, duration: 450.ms),
                    const SizedBox(height: 40),
                    
                    // Start Game Button with Rocket Icon
                    SizedBox(
                      width: double.infinity,
                      child: GameButton(
                        onPressed: () {
                          AudioService.instance.playTransition();
                          setState(() {
                            _showIntro = false;
                          });
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'শুরু করুন',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Hind Siliguri',
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(
                              Icons.rocket_launch_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ).animate().fade(delay: 500.ms, duration: 500.ms).slideY(begin: 0.1, end: 0),
                    
                    const SizedBox(height: 24),
                    
                    // Bottom Goal indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFFFDFE0), // light pink/red
                          ),
                          child: const Icon(
                            Icons.track_changes_rounded, // Target symbol
                            color: Color(0xFFFF4B4B),
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'আজকের লক্ষ্য: সব কনসেপ্ট পরিষ্কার করা',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF777777),
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Hind Siliguri',
                          ),
                        ),
                      ],
                    ).animate().fade(delay: 650.ms, duration: 500.ms),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: Consumer<LevelPlayController>(
        builder: (context, controller, child) {
          if (_showIntro) {
            return _buildIntroScreen(controller);
          }

          final isQuiz = controller.currentNode is QuizNode;
          final isBasics = controller.isInBasicsPhase;

          // Progress bar color based on phase
          final progressColor = isBasics ? const Color(0xFFFFC800) : const Color(0xFF58CC02);
          final progressDarkColor = isBasics ? const Color(0xFFE5A800) : const Color(0xFF46A302);

          return Scaffold(
            backgroundColor: const Color(0xFFF7F7F7), // Polar (light)
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
              leadingWidth: 160,
              leading: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isBasics && controller.currentIndex > 0)
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFFAFAFAF), size: 20),
                      onPressed: _goToPrevious,
                    ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFFAFAFAF)),
                    onPressed: () => Navigator.pop(context),
                  ),
                  // Coins Display
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E5E5), width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CachedNetworkImage(
                          imageUrl: context.read<RemoteConfigService>().pekoCoinUrl,
                          width: 20,
                          height: 20,
                          errorWidget: (context, url, error) => const Icon(Icons.monetization_on, color: Color(0xFFFFC800), size: 20),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${controller.coinsEarned}',
                          style: const TextStyle(
                            color: Color(0xFFFFC800),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ).animate(key: ValueKey(controller.coinsEarned)).scaleXY(begin: 1.2, end: 1.0, duration: 300.ms, curve: Curves.bounceOut),
                ],
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 18,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5E5E5), // Swan track
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(50),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  return Stack(
                                    children: [
                                      AnimatedContainer(
                                        duration: 500.ms,
                                        curve: Curves.easeOut,
                                        width: constraints.maxWidth * controller.progress,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(50),
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              progressColor,
                                              progressDarkColor,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          controller.progressText,
                          style: TextStyle(
                            color: progressColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Hearts
                  Row(
                    children: [
                      const Icon(Icons.favorite, color: Color(0xFFFF4B4B), size: 22),
                      const SizedBox(width: 4),
                      Text('${controller.hearts}', style: const TextStyle(color: Color(0xFFFF4B4B), fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ],
              ),
            ),
            body: Stack(
              children: [
                PageView.builder(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: controller.totalNodes,
                  itemBuilder: (context, index) {
                    final node = controller.nodes[index];
                    if (node is ConceptNode) {
                      return ConceptSlide(
                        node: node,
                        onUnderstand: () {
                          if (index == controller.currentIndex) _goToNext();
                        },
                      );
                    } else if (node is McqNode) {
                      return McqSlide(
                        node: node, 
                        currentSelection: _currentSelection,
                        isChecked: _isChecked,
                        isCorrect: _isCorrect,
                        onSelectionChanged: (val) => setState(() => _currentSelection = val),
                      );
                    } else if (node is DragWordsNode) {
                      return DragWordsSlide(
                        key: ValueKey('drag_${index}_$_resetCounter'),
                        node: node, 
                        isChecked: _isChecked,
                        isCorrect: _isCorrect,
                        onSelectionChanged: (val) => setState(() => _currentSelection = val),
                      );
                    } else if (node is DragWordsDashNode) {
                      return DragWordsDashSlide(
                        key: ValueKey('dash_${index}_$_resetCounter'),
                        node: node, 
                        isChecked: _isChecked,
                        isCorrect: _isCorrect,
                        onSelectionChanged: (val) => setState(() => _currentSelection = val),
                      );
                    }
                    return const Center(child: Text("Unknown node type", style: TextStyle(color: Color(0xFF4B4B4B))));
                  },
                ),

                // Bottom Check Button for Quiz
                if (isQuiz && !_isChecked)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: EdgeInsets.only(
                        left: 16, right: 16, top: 16,
                        bottom: MediaQuery.of(context).padding.bottom + 16,
                      ),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(top: BorderSide(color: Color(0xFFE5E5E5), width: 2)),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: _currentSelection != null ? _resetSelection : null,
                            child: Container(
                              height: 50,
                              width: 50,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _currentSelection != null ? const Color(0xFFE5E5E5) : const Color(0xFFF0F0F0), 
                                  width: 2
                                ),
                                boxShadow: _currentSelection != null ? const [
                                  BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 3), blurRadius: 0)
                                ] : [],
                              ),
                              child: Icon(Icons.refresh_rounded, color: _currentSelection != null ? const Color(0xFF1CB0F6) : const Color(0xFFAFAFAF)),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: GameButton(
                              text: 'যাচাই করুন',
                              color: const Color(0xFF58CC02),
                              shadowColor: const Color(0xFF46A302),
                              onPressed: _currentSelection != null ? _checkAnswer : null,
                            ),
                          ),
                        ],
                      ),
                    ).animate().slideY(begin: 1, end: 0, curve: Curves.easeOutCubic, duration: 350.ms),
                  ),

                // Feedback Bottom Sheet overlay
                if (_isChecked)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: EdgeInsets.only(
                        left: 24, 
                        right: 24, 
                        top: 36, 
                        bottom: MediaQuery.of(context).padding.bottom + 36,
                      ),
                      decoration: BoxDecoration(
                        color: _isCorrect ? const Color(0xFFD7FFB8) : const Color(0xFFFFDFE0),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.08), offset: const Offset(0, -4), blurRadius: 10),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _isCorrect ? Icons.check_circle : Icons.cancel,
                                color: _isCorrect ? const Color(0xFF58CC02) : const Color(0xFFFF4B4B),
                                size: 32,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _isCorrect ? 'সাবাস!' : 'ভুল হয়েছে!',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: _isCorrect ? const Color(0xFF58CC02) : const Color(0xFFFF4B4B),
                                  fontFamily: 'Hind Siliguri',
                                ),
                              ),
                            ],
                          ),
                          if (!_isCorrect && (controller.currentNode as QuizNode).explainIfWrong != null) ...[
                            const SizedBox(height: 12),
                            RichText(
                              text: RichTextParser.parse(
                                (controller.currentNode as QuizNode).explainIfWrong!,
                                defaultStyle: const TextStyle(
                                  fontSize: 16,
                                  color: Color(0xFFCC3333),
                                  fontFamily: 'Hind Siliguri',
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          GameButton(
                            text: 'চালিয়ে যান',
                            color: _isCorrect ? const Color(0xFF58CC02) : const Color(0xFFFF4B4B),
                            shadowColor: _isCorrect ? const Color(0xFF46A302) : const Color(0xFFE53E3E),
                            onPressed: _goToNext,
                          ),
                        ],
                      ),
                    ).animate().slideY(begin: 1, end: 0, curve: Curves.easeOutBack, duration: 400.ms),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
