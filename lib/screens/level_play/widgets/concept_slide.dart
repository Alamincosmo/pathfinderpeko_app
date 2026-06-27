import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../models/level_play_models.dart';
import '../../../utils/rich_text_parser.dart';
import '../../../widgets/game_button.dart';

class ConceptSlide extends StatefulWidget {
  final ConceptNode node;
  final VoidCallback onUnderstand;

  const ConceptSlide({
    super.key,
    required this.node,
    required this.onUnderstand,
  });

  @override
  State<ConceptSlide> createState() => _ConceptSlideState();
}

class _ConceptSlideState extends State<ConceptSlide> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFF4B4B4B); // Eel

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title
          Text(
            widget.node.title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: textColor,
              fontFamily: 'Hind Siliguri',
            ),
          ).animate().fade(duration: 300.ms).slideY(begin: 0.1, end: 0),
          const SizedBox(height: 24),

          // Definition
          RichText(
            text: RichTextParser.parse(
              widget.node.definition,
              defaultStyle: const TextStyle(
                fontSize: 18,
                color: textColor,
                fontFamily: 'Hind Siliguri',
                height: 1.5,
              ),
            ),
          ).animate().fade(delay: 200.ms, duration: 300.ms),
          const SizedBox(height: 24),

          // Image if any
          if (widget.node.imageUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: CachedNetworkImage(
                imageUrl: widget.node.imageUrl!,
                placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                errorWidget: (context, url, error) => const SizedBox(),
                fit: BoxFit.cover,
              ),
            ).animate().fade(duration: 400.ms).scale(begin: const Offset(0.95, 0.95)),
            const SizedBox(height: 24),
          ],

          // Expandable Explanation
          if (widget.node.explanation.isNotEmpty) ...[
            // "Tap to understand" button — shown only when collapsed
            if (!_isExpanded)
              Align(
                alignment: Alignment.center,
                child: GameButton(
                  text: 'বিস্তারিত জানতে ট্যাপ করো',
                  color: const Color(0xFF1CB0F6), // Macaw Blue
                  shadowColor: const Color(0xFF1899D6),
                  onPressed: () => setState(() => _isExpanded = true),
                ),
              ),

            // Explanation content — smooth expand + fade
            AnimatedSize(
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeInOutCubic,
              clipBehavior: Clip.hardEdge,
              alignment: Alignment.topCenter,
              child: _isExpanded
                  ? AnimatedOpacity(
                      opacity: _isExpanded ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 800),
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 16),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE), // Light sky blue
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFBAE6FD), width: 1.5),
                        ),
                        child: RichText(
                          text: RichTextParser.parse(
                            widget.node.explanation,
                            defaultStyle: const TextStyle(
                              fontSize: 17,
                              color: textColor,
                              fontFamily: 'Hind Siliguri',
                              height: 1.6,
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
          
          const SizedBox(height: 32),
          
          // Next Button
          if (widget.node.explanation.isEmpty || _isExpanded)
            GameButton(
              text: 'পরবর্তী',
              color: const Color(0xFF58CC02), // Feather Green
              shadowColor: const Color(0xFF46A302),
              onPressed: widget.onUnderstand,
            ).animate().fade(duration: 300.ms).slideY(begin: 0.15, end: 0),
            
          const SizedBox(height: 80), // Padding
        ],
      ),
    );
  }
}
