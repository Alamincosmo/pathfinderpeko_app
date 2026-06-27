import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Renders a single animated sprite from a spritesheet.
/// Extracts individual frames and loops them.
class SpriteAnimator extends StatefulWidget {
  final String assetPath;
  final int columns;
  final int rows;
  final int totalFrames;
  final double frameWidth;   // in spritesheet pixels
  final double frameHeight;  // in spritesheet pixels
  final double displaySize;  // display size on screen
  final Duration frameDuration;

  const SpriteAnimator({
    super.key,
    required this.assetPath,
    this.columns = 8,
    this.rows = 6,
    this.totalFrames = 47,
    this.frameWidth = 800,
    this.frameHeight = 800,
    this.displaySize = 80,
    this.frameDuration = const Duration(milliseconds: 60),
  });

  @override
  State<SpriteAnimator> createState() => _SpriteAnimatorState();
}

class _SpriteAnimatorState extends State<SpriteAnimator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<int> _frameAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.frameDuration * widget.totalFrames,
    )..repeat();

    _frameAnimation = IntTween(begin: 0, end: widget.totalFrames - 1)
        .animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _frameAnimation,
      builder: (context, child) {
        final currentFrame = _frameAnimation.value;
        final col = currentFrame % widget.columns;
        final row = currentFrame ~/ widget.columns;

        // --- MEMORY OPTIMIZATION (PRO-TRICK) ---
        final double maxPhysicalSizePerFrame = widget.displaySize * 3.5 * 3.0;
        final int frameCacheSize = maxPhysicalSizePerFrame.clamp(100.0, 350.0).toInt();

        final int targetCacheWidth = frameCacheSize * widget.columns;
        final int targetCacheHeight = frameCacheSize * widget.rows;

        final isNetwork = widget.assetPath.startsWith('http');
        // Simple check for local absolute paths (from path_provider)
        final isLocalFile = widget.assetPath.startsWith('/') || widget.assetPath.startsWith('C:') || widget.assetPath.contains('data/user/');

        return SizedBox(
          width: widget.displaySize,
          height: widget.displaySize,
          child: ClipRect(
            child: OverflowBox(
              maxWidth: widget.displaySize * widget.columns,
              maxHeight: widget.displaySize * widget.rows,
              alignment: Alignment.topLeft,
              child: Transform.translate(
                offset: Offset(
                  -col * widget.displaySize,
                  -row * widget.displaySize,
                ),
                child: isNetwork
                    ? CachedNetworkImage(
                        imageUrl: widget.assetPath,
                        width: widget.displaySize * widget.columns,
                        height: widget.displaySize * widget.rows,
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.medium,
                        memCacheWidth: targetCacheWidth, // RAM optimization restored
                        placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                        errorWidget: (context, url, error) => const Icon(Icons.error, color: Colors.red, size: 40),
                      )
                    : isLocalFile 
                        ? Image.file(
                            File(widget.assetPath),
                            width: widget.displaySize * widget.columns,
                            height: widget.displaySize * widget.rows,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.medium,
                            cacheWidth: targetCacheWidth,
                            cacheHeight: targetCacheHeight,
                          )
                        : Image.asset(
                            widget.assetPath,
                            width: widget.displaySize * widget.columns,
                            height: widget.displaySize * widget.rows,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.medium,
                            cacheWidth: targetCacheWidth,
                            cacheHeight: targetCacheHeight,
                          ),
              ),
            ),
          ),
        );
      },
    );
  }
}
