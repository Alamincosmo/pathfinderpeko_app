import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ProgressHeader extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final VoidCallback? onClose;

  const ProgressHeader({
    super.key,
    required this.currentStep,
    this.totalSteps = 4, // Updated to 4 steps
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate progress ratio (avoid division by zero)
    // If currentStep == 0, show a small sliver of progress (e.g. 15%) per prompt rule "Never show a 0% progress bar"
    final double baseRatio = currentStep / (totalSteps - 1);
    final double progressRatio = baseRatio == 0 ? 0.15 : baseRatio.clamp(0.15, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.pagePaddingH,
        vertical: 16,
      ),
      child: Row(
        children: [
          // Close button
          GestureDetector(
            onTap: onClose ?? () => Navigator.of(context).maybePop(),
            child: const Icon(
              Icons.close_rounded,
              color: AppColors.textSecondary,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          // 3D Progress Bar
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Container(
                  height: 16,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E5E5), // Background of bar
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Stack(
                    children: [
                      // Animated Fill
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutBack, // Springy feel
                        width: constraints.maxWidth * progressRatio,
                        height: 16,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(8),
                          border: const Border(
                            bottom: BorderSide(
                              color: AppColors.primaryDark,
                              width: 3,
                            ),
                          ),
                        ),
                        // A subtle white shine could be added here for extra polish
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            height: 4,
                            margin: const EdgeInsets.only(top: 2, left: 6, right: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 16),
          // Heart or Streak icon could go here if needed, currently empty space to balance the close button
          const SizedBox(width: 28),
        ],
      ),
    );
  }
}
