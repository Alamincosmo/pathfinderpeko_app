import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// A capsule-style progress bar (like a health bar but with capsule segments).
/// Shows [filled] out of [total] capsules.
class CapsuleProgressBar extends StatelessWidget {
  final int total;
  final int filled;
  final double capsuleWidth;
  final double capsuleHeight;
  final double spacing;

  const CapsuleProgressBar({
    super.key,
    this.total = 5,
    this.filled = 3,
    this.capsuleWidth = 10,
    this.capsuleHeight = 18,
    this.spacing = 3,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(total, (index) {
          final isFilled = index < filled;
          return Container(
            width: capsuleWidth,
            height: capsuleHeight,
            margin: EdgeInsets.only(right: index < total - 1 ? spacing : 0),
            decoration: BoxDecoration(
              color: isFilled
                  ? AppColors.primary           // Bright Green for filled
                  : Colors.white.withValues(alpha: 0.2),  // Dim for empty
              borderRadius: BorderRadius.circular(capsuleWidth / 2),
              border: Border.all(
                color: isFilled
                    ? AppColors.primaryDark
                    : Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
              boxShadow: isFilled
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        blurRadius: 4,
                        spreadRadius: 0,
                      ),
                    ]
                  : null,
            ),
          );
        }),
      ),
    );
  }
}
