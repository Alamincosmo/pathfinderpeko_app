import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../data/models/user_model.dart';
import '../../../logic/auth/auth_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/pathfinder_button.dart';
import '../../../widgets/pathfinder_field.dart';
import '../home_preview_screen.dart';

class Step3Account extends StatefulWidget {
  final UserModel userModel;
  final VoidCallback onBack;
  final void Function(UserModel) onUpdate;

  const Step3Account({
    super.key,
    required this.userModel,
    required this.onBack,
    required this.onUpdate,
  });

  @override
  State<Step3Account> createState() => _Step3AccountState();
}

class _Step3AccountState extends State<Step3Account> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final FocusNode _phoneFocusNode = FocusNode();

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _showConfetti = false;
  double _passwordStrength = 0;
  bool _hasShownPhoneTooltip = false;

  @override
  void initState() {
    super.initState();
    _phoneFocusNode.addListener(() {
      if (_phoneFocusNode.hasFocus && !_hasShownPhoneTooltip) {
        _hasShownPhoneTooltip = true;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('এই নম্বরটি ভবিষ্যতে পুরস্কার জেতার পর পাঠানোর জন্য ব্যবহার হবে!',
                      style: AppTextStyles.body.copyWith(color: Colors.white)),
                ),
              ],
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _phoneFocusNode.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _evaluatePasswordStrength(String password) {
    double strength = 0;
    if (password.length >= 8) strength += 0.25;
    if (password.length >= 12) strength += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(password)) strength += 0.15;
    if (RegExp(r'[0-9]').hasMatch(password)) strength += 0.15;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) {
      strength += 0.2;
    }
    setState(() => _passwordStrength = strength.clamp(0.0, 1.0));
  }

  Color _strengthColor() {
    if (_passwordStrength < 0.35) return AppColors.error;
    if (_passwordStrength < 0.7) return const Color(0xFFFFC107);
    return AppColors.success;
  }

  String _strengthLabel() {
    if (_passwordStrength < 0.35) return 'দুর্বল';
    if (_passwordStrength < 0.7) return 'মাঝারি';
    return 'শক্তিশালী';
  }

  Future<void> _handleCreateAccount() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final updatedUser = widget.userModel.copyWith(
      phone: _phoneController.text.trim(),
    );
    widget.onUpdate(updatedUser);

    try {
      final success = await context.read<AuthProvider>().registerWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            newUserDetails: updatedUser,
          );

      if (success && mounted) {
        setState(() {
          _isLoading = false;
          _showConfetti = true;
        });

        // Wait for confetti, then navigate
        await Future.delayed(const Duration(milliseconds: 1200));

        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => const HomePreviewScreen(),
              transitionsBuilder: (_, a, __, child) =>
                  FadeTransition(opacity: a, child: child),
              transitionDuration: const Duration(milliseconds: 600),
            ),
            (route) => false,
          );
        }
      } else if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('অ্যাকাউন্ট তৈরি করা ব্যর্থ হয়েছে।',
                style: AppTextStyles.body.copyWith(color: Colors.white)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        String errorMsg = 'অ্যাকাউন্ট তৈরি করতে সমস্যা হয়েছে। আবার চেষ্টা করো।';
        if (e.toString().contains('email-already-in-use')) {
          errorMsg = 'এই ইমেইলটি ইতিপূর্বে ব্যবহার করা হয়েছে। অন্য ইমেইল দাও।';
        } else if (e.toString().contains('weak-password')) {
          errorMsg = 'পাসওয়ার্ডটি খুবই দুর্বল। শক্তিশালী পাসওয়ার্ড দাও।';
        } else if (e.toString().contains('invalid-email')) {
          errorMsg = 'ইমেইল এড্রেসটি সঠিক নয়।';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg,
                style: AppTextStyles.body.copyWith(color: Colors.white)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isGoogleLoading = true);
    
    // Pass the collected userModel to AuthProvider
    final success = await context.read<AuthProvider>().signInWithGoogle(newUserDetails: widget.userModel);

    if (mounted) {
      if (success) {
        // Success
        setState(() {
          _isGoogleLoading = false;
          _showConfetti = true;
        });
        await Future.delayed(const Duration(milliseconds: 1200));
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const HomePreviewScreen()),
            (route) => false,
          );
        }
      } else {
        // Failed or canceled
        setState(() => _isGoogleLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Google Sign-In বাতিল হয়েছে বা কোনো সমস্যা হয়েছে',
                style: AppTextStyles.body.copyWith(color: Colors.white)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.pagePaddingH,
            vertical: 16,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('প্রায় শেষ! Account তৈরি করো',
                    style: AppTextStyles.heading1),
                const SizedBox(height: 28),

                // 1. WhatsApp Number
                Text('WhatsApp নম্বর *', style: AppTextStyles.formLabel),
                const SizedBox(height: 8),
                PathfinderField(
                  controller: _phoneController,
                  focusNode: _phoneFocusNode,
                  hintText: '01XXXXXXXXX',
                  icon: Icons.phone_android_rounded,
                  prefixText: '+880  ',
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'নম্বর দাও';
                    }
                    final digits = value.replaceAll(RegExp(r'\D'), '');
                    if (digits.length != 11 && digits.length != 10) {
                      return 'সঠিক ১১ ডিজিট নম্বর দাও';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // 2. Email
                Text('Gmail / Email *', style: AppTextStyles.formLabel),
                const SizedBox(height: 8),
                PathfinderField(
                  controller: _emailController,
                  hintText: 'তোমার Gmail address',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Email দাও';
                    }
                    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                      return 'সঠিক Email দাও';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // 3. Password
                Text('পাসওয়ার্ড *', style: AppTextStyles.formLabel),
                const SizedBox(height: 8),
                PathfinderField(
                  controller: _passwordController,
                  hintText: 'কমপক্ষে ৮ অক্ষর',
                  icon: Icons.lock_outline,
                  obscureText: true,
                  onChanged: _evaluatePasswordStrength,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'পাসওয়ার্ড দাও';
                    }
                    if (value.length < 8) {
                      return 'কমপক্ষে ৮ অক্ষর দাও';
                    }
                    return null;
                  },
                ),
                if (_passwordController.text.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: _passwordStrength,
                            backgroundColor: AppColors.fieldBorder,
                            color: _strengthColor(),
                            minHeight: 6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _strengthLabel(),
                        style: AppTextStyles.caption.copyWith(
                          color: _strengthColor(),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),

                // Bottom buttons
                Row(
                  children: [
                    Expanded(
                      child: PathfinderButton(
                        text: '← আগে যাও',
                        isOutlined: true,
                        onPressed: widget.onBack,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: PathfinderButton(
                        text: '✅ Account তৈরি করো',
                        isLoading: _isLoading,
                        onPressed: _handleCreateAccount,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Divider
                Row(
                  children: [
                    Expanded(
                      child: Container(
                          height: 1, color: AppColors.fieldBorder),
                    ),
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('অথবা',
                          style: AppTextStyles.caption),
                    ),
                    Expanded(
                      child: Container(
                          height: 1, color: AppColors.fieldBorder),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Google Sign-In at the bottom
                _GoogleButton(
                  isLoading: _isGoogleLoading,
                  onPressed: _handleGoogleSignIn,
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),

        // Confetti overlay
        if (_showConfetti) const _ConfettiOverlay(),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Google Button (reused)
// ─────────────────────────────────────────────

class _GoogleButton extends StatefulWidget {
  final bool isLoading;
  final VoidCallback onPressed;

  const _GoogleButton({required this.isLoading, required this.onPressed});

  @override
  State<_GoogleButton> createState() => _GoogleButtonState();
}

class _GoogleButtonState extends State<_GoogleButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.isLoading;

    return GestureDetector(
      onTapDown: isDisabled ? null : (_) => setState(() => _isPressed = true),
      onTapUp: isDisabled
          ? null
          : (_) {
              setState(() => _isPressed = false);
              widget.onPressed();
            },
      onTapCancel: isDisabled ? null : () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        transform: Matrix4.translationValues(0, _isPressed ? 6 : 0, 0),
        height: AppSizes.buttonHeight,
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A), // Premium Dark
          borderRadius: BorderRadius.circular(AppSizes.borderRadiusButton),
          boxShadow: [
            if (!_isPressed)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
          ],
        ),
        child: Center(
          child: widget.isLoading
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.textSecondary,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10), // 50%
                          child: Image.asset(
                            'assets/images/googleIcon.png',
                            width: 20,
                            height: 20,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        'Google দিয়ে অ্যাকাউন্ট তৈরি করো',
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
          ),
        ).animate(onPlay: (c) => c.repeat()).shimmer(
          delay: 1500.ms,
          duration: 1200.ms,
          color: Colors.white.withValues(alpha: 0.4), // Much brighter shine
        ),
    );
  }
}

// ─────────────────────────────────────────────
// Confetti Particle Burst (CustomPainter)
// ─────────────────────────────────────────────

class _ConfettiOverlay extends StatefulWidget {
  const _ConfettiOverlay();

  @override
  State<_ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<_ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final random = Random();
    _particles = List.generate(30, (_) {
      return _Particle(
        x: 0,
        y: 0,
        vx: (random.nextDouble() - 0.5) * 8,
        vy: -random.nextDouble() * 10 - 2,
        color: [
          AppColors.primary,
          AppColors.accent,
          const Color(0xFFFFD700),
          const Color(0xFFFF6B6B),
          const Color(0xFF48DBFB),
        ][random.nextInt(5)],
        size: 4 + random.nextDouble() * 6,
      );
    });

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    _controller.addListener(() {
      for (var p in _particles) {
        p.x += p.vx;
        p.y += p.vy;
        p.vy += 0.3; // gravity
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _ConfettiPainter(
                particles: _particles,
                centerX: size.width / 2,
                centerY: size.height * 0.7,
                opacity: 1.0 - _controller.value,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Particle {
  double x, y, vx, vy;
  Color color;
  double size;

  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double centerX;
  final double centerY;
  final double opacity;

  _ConfettiPainter({
    required this.particles,
    required this.centerX,
    required this.centerY,
    required this.opacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var p in particles) {
      final paint = Paint()
        ..color = p.color.withValues(alpha: opacity.clamp(0.0, 1.0));
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(centerX + p.x, centerY + p.y),
          width: p.size,
          height: p.size,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => true;
}
