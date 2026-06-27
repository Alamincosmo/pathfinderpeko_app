import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/sound_service.dart';

class PathfinderButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isOutlined;
  final bool isLoading;
  final bool isSuccess;
  final IconData? icon;
  final Widget? prefixWidget;

  const PathfinderButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isOutlined = false,
    this.isLoading = false,
    this.isSuccess = false,
    this.icon,
    this.prefixWidget,
  });

  @override
  State<PathfinderButton> createState() => _PathfinderButtonState();
}

class _PathfinderButtonState extends State<PathfinderButton>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.onPressed == null || widget.isLoading;

    return GestureDetector(
      onTapDown: isDisabled ? null : (_) => setState(() => _isPressed = true),
      onTapUp: isDisabled
          ? null
          : (_) {
              setState(() => _isPressed = false);
              SoundService().playTap();
              widget.onPressed?.call();
            },
      onTapCancel: isDisabled
          ? null
          : () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        transform: Matrix4.translationValues(0, _isPressed ? 6 : 0, 0),
        height: AppSizes.buttonHeight,
        decoration: BoxDecoration(
          color: widget.isSuccess
              ? AppColors.success
              : widget.isOutlined
                  ? Colors.white
                  : isDisabled
                      ? AppColors.primary.withValues(alpha: 0.5)
                      : AppColors.primary,
          borderRadius: BorderRadius.circular(16), // Duolingo style radius
          border: widget.isOutlined
              ? Border.all(color: AppColors.fieldBorder, width: 2)
              : Border.all(
                  color: widget.isSuccess
                      ? const Color(0xFF1EA850)
                      : isDisabled
                          ? Colors.transparent
                          : AppColors.primaryDark,
                  width: 2),
          boxShadow: isDisabled
              ? null
              : [
                  if (!_isPressed)
                    BoxShadow(
                      color: widget.isOutlined
                          ? AppColors.fieldBorder
                          : widget.isSuccess
                              ? const Color(0xFF1EA850)
                              : AppColors.primaryDark,
                      blurRadius: 0,
                      offset: const Offset(0, 6), // Thicker 3D block
                    ),
                ],
        ),
          child: Center(
            child: widget.isLoading
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : widget.isSuccess
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 28)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.prefixWidget != null) ...[
                            widget.prefixWidget!,
                            const SizedBox(width: 10),
                          ] else if (widget.icon != null) ...[
                            Icon(
                              widget.icon,
                              color: widget.isOutlined
                                  ? AppColors.primary
                                  : Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                          ],
                          Text(
                            widget.text,
                            style: widget.isOutlined
                                ? AppTextStyles.buttonTextOutlined
                                : AppTextStyles.buttonText,
                          ),
                        ],
                      ),
          ).animate(onPlay: (c) => c.repeat()).shimmer(
            delay: 3.seconds,
            duration: 1200.ms,
            color: Colors.white.withValues(alpha: 0.5),
            angle: 1,
          ),
        ),
    );
  }
}
