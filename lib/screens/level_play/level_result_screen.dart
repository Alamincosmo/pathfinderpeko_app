import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../widgets/game_button.dart';
import '../../services/audio_service.dart';

class LevelResultScreen extends StatefulWidget {
  final int coinsEarned;
  final String pekoCoinUrl;
  final int totalQuestions;
  final int correctAnswers;
  final int remainingHearts;

  const LevelResultScreen({
    super.key,
    required this.coinsEarned,
    required this.pekoCoinUrl,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.remainingHearts,
  });

  @override
  State<LevelResultScreen> createState() => _LevelResultScreenState();
}

class _LevelResultScreenState extends State<LevelResultScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playTransition();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Calculate Accuracy
    final double accuracy = widget.totalQuestions > 0 
        ? (widget.correctAnswers / widget.totalQuestions) * 100 
        : 100;
        
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      
                      // Lottie Robot Animation
                      SizedBox(
                        height: 220,
                        child: Lottie.asset(
                          'assets/images/robot.json', // using json fallback
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.smart_toy_rounded,
                            size: 100,
                            color: Color(0xFFFFC800),
                          ),
                        ),
                      ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack).fade(),
                      
                      const SizedBox(height: 30),
                      
                      // Title Text
                      const Text(
                        'দারুণ খেলেছো!',
                        style: TextStyle(
                          color: Color(0xFFFFC800),
                          fontFamily: 'Hind Siliguri',
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(
                              color: Color(0x33FFC800),
                              offset: Offset(0, 4),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ).animate().slideY(begin: 0.5, end: 0, duration: 600.ms, curve: Curves.easeOutBack).fade(),
                      
                      const SizedBox(height: 8),
                      
                      const Text(
                        'এভাবেই এগিয়ে চলো, তোমার পারফরম্যান্স অসাধারণ!',
                        style: TextStyle(
                          color: Color(0xFF777777),
                          fontFamily: 'Hind Siliguri',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ).animate().slideY(begin: 0.5, end: 0, delay: 100.ms, duration: 600.ms, curve: Curves.easeOutBack).fade(),
                      
                      const SizedBox(height: 40),
                      
                      // Stats Row
                      Row(
                        children: [
                          // 1. Total XP
                          Expanded(
                            child: _buildStatCard(
                              title: 'TOTAL XP',
                              color: const Color(0xFFFFC800),
                              icon: Icons.bolt_rounded,
                              value: '+${widget.coinsEarned}',
                              imageUrl: widget.pekoCoinUrl,
                              delay: 300,
                            ),
                          ),
                          const SizedBox(width: 12),
                          // 2. Accuracy
                          Expanded(
                            child: _buildStatCard(
                              title: 'সঠিক',
                              color: const Color(0xFF58CC02),
                              icon: Icons.track_changes_rounded,
                              value: '${accuracy.round()}%',
                              subtitle: '${widget.correctAnswers}/${widget.totalQuestions}',
                              delay: 450,
                            ),
                          ),
                          const SizedBox(width: 12),
                          // 3. Hearts
                          Expanded(
                            child: _buildStatCard(
                              title: 'হার্ট',
                              color: const Color(0xFFFF4B4B),
                              icon: Icons.favorite_rounded,
                              value: '${widget.remainingHearts}',
                              delay: 600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // Bottom Continue Button
            Container(
              padding: EdgeInsets.only(
                left: 20, 
                right: 20, 
                top: 20, 
                bottom: MediaQuery.of(context).padding.bottom + 20
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Colors.grey.shade200, width: 2),
                ),
              ),
              child: GameButton(
                text: 'পরবর্তী ধাপে চলো',
                color: const Color(0xFF58CC02),
                shadowColor: const Color(0xFF58A700),
                onPressed: () {
                  AudioService.instance.playTransition();
                  Navigator.pop(context, true);
                },
              ),
            ).animate().slideY(begin: 1.0, end: 0, delay: 700.ms, duration: 400.ms, curve: Curves.easeOut),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required Color color,
    required IconData icon,
    required String value,
    String? subtitle,
    String? imageUrl,
    required int delay,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
        boxShadow: [
          // Duolingo 3D shadow effect
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            offset: const Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          // Header Label
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
              ),
            ),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ),
          // Value Area
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (imageUrl != null && imageUrl.isNotEmpty)
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 10, spreadRadius: 2)
                          ]
                        ),
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Icon(icon, color: color, size: 28),
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8, spreadRadius: 1)
                          ]
                        ),
                        child: Icon(icon, color: color, size: 28),
                      ),
                    const SizedBox(width: 6),
                    Text(
                      value,
                      style: TextStyle(
                        color: color,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: color.withValues(alpha: 0.8),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ]
              ],
            ),
          ),
        ],
      ),
    ).animate().scale(delay: delay.ms, duration: 400.ms, curve: Curves.easeOutBack);
  }
}
