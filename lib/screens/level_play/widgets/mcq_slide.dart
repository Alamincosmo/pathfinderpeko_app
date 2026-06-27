// lib/screens/level_play/widgets/mcq_slide.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import '../../../models/level_play_models.dart';
import '../../../widgets/game_button.dart';

class McqSlide extends StatelessWidget {
  final McqNode node;
  final String? currentSelection;
  final bool isChecked;
  final bool isCorrect;
  final ValueChanged<String?> onSelectionChanged;

  const McqSlide({
    super.key,
    required this.node,
    required this.currentSelection,
    required this.isChecked,
    required this.isCorrect,
    required this.onSelectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFF4B4B4B); // Eel

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Question Text
          Text(
            node.question,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textColor,
              fontFamily: 'Hind Siliguri',
            ),
          ).animate().fade(duration: 300.ms).slideY(begin: 0.1, end: 0),
          const SizedBox(height: 24),

          // Image if present
          if (node.imageUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: CachedNetworkImage(
                imageUrl: node.imageUrl!,
                placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                errorWidget: (context, url, error) => const SizedBox(),
                fit: BoxFit.cover,
              ),
            ).animate().fade(duration: 400.ms).scale(begin: const Offset(0.95, 0.95)),
            const SizedBox(height: 24),
          ],

          // Options
          ...node.options.map((option) {
            final isSelected = currentSelection == option.id;
            final isWrongSelection = isChecked && !isCorrect && isSelected;
            final isCorrectOption = isChecked && isCorrect && option.id == node.correctOptionId;

            // Duolingo 2026 color states
            Color bgColor = Colors.white;
            Color borderColor = const Color(0xFFE5E5E5); // Swan
            Color shadowColor = const Color(0xFFE5E5E5);
            Color textC = textColor;

            if (isCorrectOption) {
              bgColor = const Color(0xFF58CC02).withValues(alpha: 0.15); // Clear transparent green glass
              borderColor = const Color(0xFF58CC02).withValues(alpha: 0.4); // Semi-transparent glass green
              shadowColor = const Color(0xFF58CC02).withValues(alpha: 0.15);
              textC = const Color(0xFF58CC02);
            } else if (isWrongSelection) {
              bgColor = const Color(0xFFFF4B4B).withValues(alpha: 0.10); // Clear transparent red glass
              borderColor = const Color(0xFFFF4B4B).withValues(alpha: 0.4); // Semi-transparent glass red
              shadowColor = const Color(0xFFFF4B4B).withValues(alpha: 0.15);
              textC = const Color(0xFFFF4B4B);
            } else if (isSelected) {
              bgColor = const Color(0xFFDDF4FF); // Light blue tint
              borderColor = const Color(0xFF1CB0F6); // Macaw Blue
              shadowColor = const Color(0xFF1899D6);
              textC = const Color(0xFF1CB0F6);
            }

            Widget card = GameButton(
              text: option.text,
              color: bgColor,
              shadowColor: shadowColor,
              textColor: textC,
              elevation: 5.0, // Thicker 3D bottom
              dimOnDisable: false, // Don't gray out when checked!
              onPressed: isChecked ? null : () => onSelectionChanged(option.id),
              border: Border.all(color: borderColor, width: 2),
            );

            // Animations based on state
            if (isWrongSelection) {
              // Shake + light red
              card = card.animate(key: ValueKey('wrong_${option.id}'))
                  .shakeX(hz: 8, amount: 5, duration: 400.ms);
            } else if (isSelected && !isChecked) {
              // Tap bounce
              card = card.animate(key: ValueKey('selected_${option.id}'))
                  .scale(begin: const Offset(0.96, 0.96), end: const Offset(1, 1), duration: 150.ms, curve: Curves.easeOutBack);
            } else if (isCorrectOption) {
              // Pop-up + jump + green sparks + shimmer sweep inside
              card = Stack(
                clipBehavior: Clip.none,
                children: [
                  card,
                  
                  // Shimmer sweep on top of the card but without hiding text
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Shimmer.fromColors(
                          baseColor: Colors.white.withValues(alpha: 0.0), // Prevents gray artifact
                          highlightColor: Colors.white.withValues(alpha: 0.8),
                          period: const Duration(milliseconds: 1000),
                          loop: 1, // Only sweep once!
                          child: Container(color: Colors.white),
                        ),
                      ),
                    ),
                  ),

                  // Spark: Top-left
                  Positioned(
                    left: 5, top: -5,
                    child: _buildSpark(const Color(0xFF58CC02), 18, 80.ms),
                  ),
                  // Spark: Top-right
                  Positioned(
                    right: 15, top: -8,
                    child: _buildSpark(const Color(0xFF89E219), 14, 150.ms),
                  ),
                  // Spark: Bottom-right
                  Positioned(
                    right: 5, bottom: -5,
                    child: _buildSpark(const Color(0xFF58CC02), 16, 200.ms),
                  ),
                  // Spark: Left-center
                  Positioned(
                    left: -5, bottom: 10,
                    child: _buildSpark(const Color(0xFF89E219), 12, 120.ms),
                  ),
                ],
              ).animate(key: ValueKey('correct_${option.id}'))
                  .slideY(begin: 0, end: -0.2, duration: 250.ms, curve: Curves.easeOutBack)
                  .slideY(begin: 0, end: 0.2, delay: 300.ms, duration: 400.ms, curve: Curves.bounceOut) // Additive: -0.2 + 0.2 = 0
                  .scale(begin: const Offset(1, 1), end: const Offset(1.05, 1.05), duration: 250.ms, curve: Curves.easeOutBack)
                  .scale(begin: const Offset(1, 1), end: const Offset(1/1.05, 1/1.05), delay: 300.ms, duration: 400.ms, curve: Curves.bounceOut); // Additive: 1.05 * (1/1.05) = 1
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: card,
            );
          }),
          
          const SizedBox(height: 100), // Space for bottom bar
        ],
      ),
    );
  }

  /// Builds a 4-pointed star spark that pops out and fades
  Widget _buildSpark(Color color, double size, Duration delay) {
    return Icon(Icons.star_rounded, color: color, size: size)
        .animate(delay: delay)
        .scale(begin: const Offset(0, 0), end: const Offset(1.3, 1.3), duration: 250.ms, curve: Curves.easeOutBack)
        .fade(begin: 1, end: 0, delay: 200.ms, duration: 300.ms)
        .slide(
          begin: const Offset(0, 0),
          end: Offset(
            (size > 16 ? -1.5 : 1.5),
            (size > 14 ? -1.0 : 1.0),
          ),
          duration: 400.ms,
        );
  }
}
