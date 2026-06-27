// lib/screens/level_play/widgets/drag_words_dash_slide.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import '../../../models/level_play_models.dart';

class DragWordsDashSlide extends StatefulWidget {
  final DragWordsDashNode node;
  final bool isChecked;
  final bool isCorrect;
  final ValueChanged<String?> onSelectionChanged;

  const DragWordsDashSlide({
    super.key,
    required this.node,
    required this.isChecked,
    required this.isCorrect,
    required this.onSelectionChanged,
  });

  @override
  State<DragWordsDashSlide> createState() => _DragWordsDashSlideState();
}

class _DragWordsDashSlideState extends State<DragWordsDashSlide> {
  List<String> _pool = [];
  final List<String> _textChunks = [];
  final List<int> _blankIndices = [];
  final Map<int, String?> _filledBlanks = {};

  @override
  void initState() {
    super.initState();
    _pool = List.from(widget.node.options);
    _parseText();
  }

  void _parseText() {
    final text = widget.node.text;
    final regex = RegExp(r'\[\[(.*?)\]\]');
    final matches = regex.allMatches(text);

    int currentIndex = 0;
    int chunkIndex = 0;

    for (final match in matches) {
      if (match.start > currentIndex) {
        _textChunks.add(text.substring(currentIndex, match.start));
        chunkIndex++;
      }
      _textChunks.add(match.group(1)!);
      _blankIndices.add(chunkIndex);
      _filledBlanks[chunkIndex] = null;
      chunkIndex++;
      currentIndex = match.end;
    }

    if (currentIndex < text.length) {
      _textChunks.add(text.substring(currentIndex));
    }
  }

  void _onOptionTapped(String option) {
    setState(() {
      for (final index in _blankIndices) {
        if (_filledBlanks[index] == null) {
          _filledBlanks[index] = option;
          _pool.remove(option);
          break;
        }
      }
    });
    _notifySelection();
  }

  void _onBlankTapped(int index) {
    final filledWord = _filledBlanks[index];
    if (filledWord != null) {
      setState(() {
        _filledBlanks[index] = null;
        _pool.add(filledWord);
      });
      _notifySelection();
    }
  }

  void _notifySelection() {
    bool allFilled = true;
    for (final index in _blankIndices) {
      if (_filledBlanks[index] == null) {
        allFilled = false;
        break;
      }
    }

    if (!allFilled) {
      widget.onSelectionChanged(null);
      return;
    }

    String result = '';
    for (int i = 0; i < _textChunks.length; i++) {
      if (_blankIndices.contains(i)) {
        result += _filledBlanks[i]!;
      } else {
        result += _textChunks[i];
      }
    }
    widget.onSelectionChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFF4B4B4B); // Eel
    const chipBg = Colors.white;
    const chipBorder = Color(0xFFE5E5E5); // Swan

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Question text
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

          // Dashed Text Area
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
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: List.generate(_textChunks.length, (i) {
                    if (_blankIndices.contains(i)) {
                      final filledWord = _filledBlanks[i];
                      return GestureDetector(
                        onTap: widget.isChecked ? null : () => _onBlankTapped(i),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: filledWord != null ? chipBg : const Color(0xFFEEEEEE),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: filledWord != null ? const Color(0xFF1CB0F6) : const Color(0xFFCCCCCC),
                              width: 2,
                            ),
                            boxShadow: filledWord != null
                                ? [const BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 2), blurRadius: 0)]
                                : [],
                          ),
                          child: Text(
                            filledWord ?? '          ',
                            style: TextStyle(
                              fontSize: 16,
                              color: filledWord != null ? const Color(0xFF1CB0F6) : Colors.transparent,
                              fontFamily: 'Hind Siliguri',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ).animate(key: ValueKey('blank_${i}_$filledWord')).scale(curve: Curves.easeOutBack, duration: 250.ms).fadeIn(),
                      );
                    } else {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6.0),
                        child: Text(
                          _textChunks[i],
                          style: const TextStyle(
                            fontSize: 17,
                            color: textColor,
                            fontFamily: 'Hind Siliguri',
                            height: 1.5,
                          ),
                        ),
                      );
                    }
                  }),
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
                  .scale(begin: const Offset(1, 1), end: const Offset(1.03, 1.03), duration: 250.ms, curve: Curves.easeOutBack)
                  .scale(begin: const Offset(1, 1), end: const Offset(1/1.03, 1/1.03), delay: 300.ms, duration: 400.ms, curve: Curves.bounceOut);
              } else if (widget.isChecked && !widget.isCorrect) {
                targetBox = targetBox.animate().shakeX(hz: 8, amount: 5, duration: 400.ms);
              }

              return targetBox;
            }
          ),

          const SizedBox(height: 24),
          const Divider(color: Color(0xFFE5E5E5)),
          const SizedBox(height: 24),

          // Options Pool
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: _pool.map((option) {
              return GestureDetector(
                onTap: () => _onOptionTapped(option),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(20), // Pill
                    border: Border.all(color: chipBorder, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFE5E5E5),
                        offset: Offset(0, 3),
                        blurRadius: 0,
                      )
                    ],
                  ),
                  child: Text(
                    option,
                    style: const TextStyle(
                      fontSize: 16,
                      color: textColor,
                      fontFamily: 'Hind Siliguri',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ).animate(key: ValueKey('pool_$option')).scale(curve: Curves.easeOutBack, duration: 250.ms).fadeIn(),
              );
            }).toList(),
          ),

          const SizedBox(height: 100),
        ],
      ),
    );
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
