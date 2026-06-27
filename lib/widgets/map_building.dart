import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';
import 'sprite_animator.dart';
import 'capsule_progress_bar.dart';

/// A single building placed on the map.
/// Shows an animated sprite, a name label, and a capsule progress bar.
/// Supports "Edit Mode" (Clash of Clans style) for dragging and saving position.
class MapBuilding extends StatefulWidget {
  final String name;
  final String spriteAsset;
  final int progressFilled;
  final int progressTotal;
  final double size;
  final int columns;
  final int rows;
  final int totalFrames;
  
  // Interaction Callbacks
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final void Function(DragUpdateDetails)? onDragUpdate;
  final VoidCallback? onSave;
  final VoidCallback? onCancel;
  final bool isEditing;
  final bool isMapInEditMode;
  final bool isValidPosition;
  final bool isColliding;
  final VoidCallback? onLongPress;

  const MapBuilding({
    super.key,
    required this.name,
    this.spriteAsset = 'assets/images/Spritesheet.webp',
    this.progressFilled = 3,
    this.progressTotal = 5,
    this.size = 80,
    this.columns = 5,
    this.rows = 8,
    this.totalFrames = 40,
    this.onTap,
    this.onDoubleTap,
    this.onDragUpdate,
    this.onSave,
    this.onCancel,
    this.isEditing = false,
    this.isMapInEditMode = false,
    this.isValidPosition = true,
    this.isColliding = false,
    this.onLongPress,
  });

  @override
  State<MapBuilding> createState() => _MapBuildingState();
}

class _MapBuildingState extends State<MapBuilding> {
  @override
  Widget build(BuildContext context) {
    // Color Logic:
    // Colliding or invalid → Red
    // Being edited and valid → Green
    // Passive building showing footprint → Neutral white
    Color glowColor;
    if (widget.isColliding || !widget.isValidPosition) {
      glowColor = Colors.redAccent;
    } else if (widget.isEditing) {
      glowColor = Colors.greenAccent;
    } else {
      glowColor = Colors.white54;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onDoubleTap: widget.onDoubleTap,
      onLongPress: widget.onLongPress,
      onPanUpdate: widget.isEditing ? widget.onDragUpdate : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ─── Name Label (Always visible, hidden in edit mode) ───
          AnimatedOpacity(
            opacity: widget.isEditing ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 250),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 100),
                child: Text(
                  widget.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),

          // ─── Progress Bar (hidden during edit) ───
          if (!widget.isEditing)
            CapsuleProgressBar(
              total: widget.progressTotal,
              filled: widget.progressFilled,
              capsuleWidth: 6,
              capsuleHeight: 12,
              spacing: 3,
            ),

          if (!widget.isEditing) const SizedBox(height: 3),

          // ─── Sprite + Footprint Ring (both centered on sprite) ───
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Isometric footprint ring - centered exactly on sprite
              if (widget.isMapInEditMode)
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(1.0, 0.5, 1.0), // Isometric squash
                  child: Container(
                    width: widget.size * 1.4,
                    height: widget.size * 1.4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: glowColor.withValues(alpha: 0.12),
                      border: Border.all(color: glowColor, width: 2),
                      boxShadow: [
                        BoxShadow(color: glowColor.withValues(alpha: 0.3), blurRadius: 12),
                      ],
                    ),
                  ).animate(onPlay: (c) => c.repeat(reverse: true))
                   .scaleXY(begin: 1.0, end: 1.04, duration: 800.ms),
                ),

              // The Sprite itself (holographic when editing)
              Opacity(
                opacity: widget.isEditing ? 0.7 : 1.0,
                child: _buildBuildingVisual(widget.spriteAsset, widget.size),
              ),
            ],
          ),

          // ─── Edit Mode Action Buttons ───
          if (widget.isEditing) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Cancel (Cross)
                GestureDetector(
                  onTap: widget.onCancel,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 6)],
                    ),
                    child: const Icon(Icons.close, color: Colors.white, size: 20),
                  ),
                ).animate().scale(delay: 100.ms, duration: 300.ms, curve: Curves.easeOutBack),
                
                const SizedBox(width: 16),
                
                // Save (Tick)
                GestureDetector(
                  onTap: widget.isValidPosition ? widget.onSave : null,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: widget.isValidPosition ? Colors.green : Colors.grey,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 6)],
                    ),
                    child: const Icon(Icons.check, color: Colors.white, size: 20),
                  ),
                ).animate().scale(delay: 200.ms, duration: 300.ms, curve: Curves.easeOutBack),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBuildingVisual(String asset, double size) {
    if (asset.endsWith('.json') || asset.endsWith('.lottie')) {
      if (asset.startsWith('http')) {
        return Lottie.network(asset, width: size, height: size, fit: BoxFit.contain);
      } else {
        return Lottie.asset(asset, width: size, height: size, fit: BoxFit.contain);
      }
    } else {
      return SpriteAnimator(
        assetPath: asset,
        columns: widget.columns,
        rows: widget.rows,
        totalFrames: widget.totalFrames,
        frameWidth: 800,
        frameHeight: 800,
        displaySize: size,
        frameDuration: const Duration(milliseconds: 60),
      );
    }
  }
}

