import 'package:flutter/material.dart';

class GameButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color color;
  final Color shadowColor;
  final Color textColor;
  final double elevation;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Widget? child; // If child is provided, text is ignored
  final Border? border; // Optional border
  final bool dimOnDisable; // Whether to turn gray when disabled

  const GameButton({
    super.key,
    this.text = '',
    required this.onPressed,
    this.color = const Color(0xFF58CC02), // Duolingo Feather Green
    this.shadowColor = const Color(0xFF46A302), // Darker green
    this.textColor = Colors.white,
    this.elevation = 4.0, // Duolingo uses ~4px
    this.borderRadius = 16.0,
    this.padding = const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
    this.child,
    this.border,
    this.dimOnDisable = true,
  });

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _isPressed = false;

  void _onTapDown(TapDownDetails details) {
    if (widget.onPressed != null) {
      setState(() => _isPressed = true);
    }
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.onPressed != null) {
      setState(() => _isPressed = false);
      widget.onPressed!();
    }
  }

  void _onTapCancel() {
    if (widget.onPressed != null) {
      setState(() => _isPressed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.onPressed == null;
    final Color effectiveColor = (isDisabled && widget.dimOnDisable) ? const Color(0xFFE5E5E5) : widget.color;
    final Color effectiveShadowColor = (isDisabled && widget.dimOnDisable) ? const Color(0xFFCCCCCC) : widget.shadowColor;
    final Color effectiveTextColor = (isDisabled && widget.dimOnDisable) ? const Color(0xFFAFAFAF) : widget.textColor;
    
    // How far the button moves down when pressed
    final double pushDistance = widget.elevation;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80), // Snappy press
        margin: EdgeInsets.only(
          top: _isPressed ? pushDistance : 0,
          bottom: _isPressed ? 0 : pushDistance,
        ),
        decoration: BoxDecoration(
          color: effectiveColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: widget.border,
          boxShadow: _isPressed
              ? []
              : [
                  BoxShadow(
                    color: effectiveShadowColor,
                    offset: Offset(0, widget.elevation),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Padding(
          padding: widget.padding,
          child: Center(
            child: widget.child ??
                Text(
                  widget.text,
                  style: TextStyle(
                    color: effectiveTextColor,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Hind Siliguri',
                  ),
                ),
          ),
        ),
      ),
    );
  }
}
