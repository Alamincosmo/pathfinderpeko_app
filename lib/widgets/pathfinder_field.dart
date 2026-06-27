import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PathfinderField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final String? labelText;
  final IconData? icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final String? helperText;
  final String? prefixText;
  final bool readOnly;
  final VoidCallback? onTap;
  final void Function(String)? onChanged;
  final Widget? suffixIcon;
  final int maxLines;
  final FocusNode? focusNode;

  const PathfinderField({
    super.key,
    required this.controller,
    required this.hintText,
    this.labelText,
    this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.helperText,
    this.prefixText,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.suffixIcon,
    this.maxLines = 1,
    this.focusNode,
  });

  @override
  State<PathfinderField> createState() => _PathfinderFieldState();
}

class _PathfinderFieldState extends State<PathfinderField> {
  bool _isFocused = false;
  bool _isObscured = true;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _isObscured = widget.obscureText;
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(() {
      setState(() => _isFocused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusField),
        boxShadow: [
          const BoxShadow(
            color: AppColors.fieldBorder, // Use the border color for shadow or slightly darker
            blurRadius: 0,
            offset: Offset(0, 4),
          ),
          if (_isFocused)
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focusNode,
        obscureText: widget.obscureText && _isObscured,
        keyboardType: widget.keyboardType,
        readOnly: widget.readOnly,
        onTap: widget.onTap,
        onChanged: widget.onChanged,
        maxLines: widget.maxLines,
        style: AppTextStyles.body.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        validator: widget.validator,
        decoration: InputDecoration(
          hintText: widget.hintText,
          labelText: widget.labelText,
          helperText: widget.helperText,
          helperStyle: AppTextStyles.caption.copyWith(
            color: AppColors.primary,
          ),
          prefixText: widget.prefixText,
          prefixStyle: AppTextStyles.body.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          prefixIcon: widget.icon != null
              ? Icon(
                  widget.icon,
                  color: _isFocused
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  size: 22,
                )
              : null,
          suffixIcon: widget.obscureText
              ? IconButton(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      _isObscured
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      key: ValueKey(_isObscured),
                      color: _isFocused
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      size: 22,
                    ),
                  ),
                  onPressed: () {
                    setState(() => _isObscured = !_isObscured);
                  },
                )
              : widget.suffixIcon,
        ),
      ),
    );
  }
}
