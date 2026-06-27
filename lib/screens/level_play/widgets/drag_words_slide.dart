// lib/screens/level_play/widgets/drag_words_slide.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import '../../../models/level_play_models.dart';

class DragWordsSlide extends StatefulWidget {
  final DragWordsNode node;
  final bool isChecked;
  final bool isCorrect;
  final ValueChanged<String?> onSelectionChanged;

  const DragWordsSlide({
    super.key,
    required this.node,
    required this.isChecked,
    required this.isCorrect,
    required this.onSelectionChanged,
  });

  @override
  State<DragWordsSlide> createState() => _DragWordsSlideState();
}

class _DragWordsSlideState extends State<DragWordsSlide> {
  List<String> _pool = [];
  final List<String> _selected = [];

  @override
  void initState() {
    super.initState();
    _pool = List.from(widget.node.wordPool);
    _pool.shuffle();
  }

  void _onWordTappedFromPool(String word) {
    setState(() {
      _pool.remove(word);
      _selected.add(word);
    });
    _notifySelection();
  }

  void _onWordTappedFromSelected(String word) {
    setState(() {
      _selected.remove(word);
      _pool.add(word);
    });
    _notifySelection();
  }

  void _notifySelection() {
    if (_selected.isEmpty) {
      widget.onSelectionChanged(null);
    } else {
      widget.onSelectionChanged(_selected.join(' '));
    }
  }

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFF4B4B4B); // Eel
    const chipBg = Colors.white;
    const chipBorder = Color(0xFFE5E5E5); // Swan
    const chipShadow = Color(0xFFE5E5E5);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Question Text
          Text(
            widget.node.question,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textColor,
              fontFamily: 'Hind Siliguri',
            ),
          ),
          const SizedBox(height: 32),

          // Target Area
          Builder(
            builder: (context) {
              Color bgColor = const Color(0xFFF7F7F7);
              Color borderColor = const Color(0xFFE5E5E5);
              if (widget.isChecked) {
                if (widget.isCorrect) {
                  bgColor = const Color(0xFF58CC02).withValues(alpha: 0.15);
                  borderColor = const Color(0xFF58CC02).withValues(alpha: 0.4);
                } else {
                  bgColor = const Color(0xFFFF4B4B).withValues(alpha: 0.10);
                  borderColor = const Color(0xFFFF4B4B).withValues(alpha: 0.4);
                }
              }

              Widget targetBox = Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 70),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor, width: 2),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _selected.map((word) {
                    return GestureDetector(
                      onTap: widget.isChecked ? null : () => _onWordTappedFromSelected(word),
                      child: _buildChip(word, chipBg, chipBorder, chipShadow, textColor),
                    );
                  }).toList(),
                ),
              );

              if (widget.isChecked && widget.isCorrect) {
                targetBox = Stack(
                  clipBehavior: Clip.none,
                  children: [
                    targetBox,
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Shimmer.fromColors(
                            baseColor: Colors.white.withValues(alpha: 0.0),
                            highlightColor: Colors.white.withValues(alpha: 0.8),
                            period: const Duration(milliseconds: 1000),
                            loop: 1,
                            child: Container(color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                    Positioned(left: 5, top: -5, child: _buildSpark(const Color(0xFF58CC02), 18, 80.ms)),
                    Positioned(right: 15, top: -8, child: _buildSpark(const Color(0xFF89E219), 14, 150.ms)),
                    Positioned(right: 5, bottom: -5, child: _buildSpark(const Color(0xFF58CC02), 16, 200.ms)),
                    Positioned(left: -5, bottom: 10, child: _buildSpark(const Color(0xFF89E219), 12, 120.ms)),
                  ],
                ).animate()
                  .slideY(begin: 0, end: -0.2, duration: 250.ms, curve: Curves.easeOutBack)
                  .slideY(begin: 0, end: 0.2, delay: 300.ms, duration: 400.ms, curve: Curves.bounceOut)
                  .scale(begin: const Offset(1, 1), end: const Offset(1.05, 1.05), duration: 250.ms, curve: Curves.easeOutBack)
                  .scale(begin: const Offset(1, 1), end: const Offset(1/1.05, 1/1.05), delay: 300.ms, duration: 400.ms, curve: Curves.bounceOut);
              } else if (widget.isChecked && !widget.isCorrect) {
                targetBox = targetBox.animate().shakeX(hz: 8, amount: 5, duration: 400.ms);
              }

              return targetBox;
            }
          ),
          
          const SizedBox(height: 24),
          const Divider(color: Color(0xFFE5E5E5)),
          const SizedBox(height: 24),

          // Word Pool
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: _pool.map((word) {
              return GestureDetector(
                onTap: () => _onWordTappedFromPool(word),
                child: _buildChip(word, chipBg, chipBorder, chipShadow, textColor),
              );
            }).toList(),
          ),

          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildChip(String text, Color bgColor, Color borderColor, Color shadowColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20), // Pill shape
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            offset: const Offset(0, 3),
            blurRadius: 0,
          )
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 16,
          color: textColor,
          fontFamily: 'Hind Siliguri',
          fontWeight: FontWeight.w600,
        ),
      ),
    ).animate(key: ValueKey(text)).scale(curve: Curves.easeOutBack, duration: 250.ms).fadeIn();
  }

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
