import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../logic/auth/auth_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/pathfinder_button.dart';
import '../../../widgets/pathfinder_field.dart';
import '../home_preview_screen.dart';
import '../onboarding/onboarding_wrapper.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isSuccess = false;
  bool _isGoogleLoading = false;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -10), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -10, end: 10), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 10, end: -6), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -6, end: 0), weight: 25),
    ]).animate(CurvedAnimation(
      parent: _shakeController,
      curve: Curves.easeOut,
    ));
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      _shakeController.forward(from: 0);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final success = await context.read<AuthProvider>().signInWithEmailAndPassword(
            _emailController.text.trim(),
            _passwordController.text,
          );

      if (success && mounted) {
        setState(() {
          _isLoading = false;
          _isSuccess = true;
        });

        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => const HomePreviewScreen(),
              transitionsBuilder: (_, a, __, child) =>
                  FadeTransition(opacity: a, child: child),
              transitionDuration: const Duration(milliseconds: 400),
            ),
            (route) => false,
          );
        }
      } else if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Login failed.',
                style: AppTextStyles.body.copyWith(color: Colors.white)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _shakeController.forward(from: 0);
        
        String errorMsg = 'লগইন করতে সমস্যা হয়েছে। আবার চেষ্টা করো।';
        if (e.toString().contains('user-not-found')) {
          errorMsg = 'এই ইমেইল দিয়ে কোনো অ্যাকাউন্ট খুঁজে পাওয়া যায়নি।';
        } else if (e.toString().contains('wrong-password')) {
          errorMsg = 'ভুল পাসওয়ার্ড। আবার চেষ্টা করো।';
        } else if (e.toString().contains('invalid-credential')) {
          errorMsg = 'ইমেইল অথবা পাসওয়ার্ড ভুল।';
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
    
    final success = await context.read<AuthProvider>().signInWithGoogle();
    
    if (mounted) {
      setState(() => _isGoogleLoading = false);
      
      if (success) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomePreviewScreen()),
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Login failed or canceled.',
                style: AppTextStyles.body.copyWith(color: Colors.white)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.pagePaddingH,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                // Back button
                GestureDetector(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Header
                Text(
                  'স্বাগতম ফিরে আসায়!',
                  style: AppTextStyles.heading1,
                ),
                const SizedBox(height: 8),
                Text(
                  'আপনার account-এ Sign In করুন',
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: 40),

                // Email field
                PathfinderField(
                  controller: _emailController,
                  hintText: 'তোমার Gmail address',
                  labelText: 'Gmail / Email',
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
                  suffixIcon: _emailController.text.isNotEmpty &&
                          RegExp(r'^[^@]+@[^@]+\.[^@]+')
                              .hasMatch(_emailController.text)
                      ? const Icon(Icons.check_circle,
                          color: AppColors.success, size: 22)
                      : null,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),

                // Password field
                PathfinderField(
                  controller: _passwordController,
                  hintText: 'পাসওয়ার্ড',
                  labelText: 'পাসওয়ার্ড',
                  icon: Icons.lock_outline,
                  obscureText: true,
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
                const SizedBox(height: 28),

                // Sign In button with shake animation
                AnimatedBuilder(
                  animation: _shakeAnimation,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(_shakeAnimation.value, 0),
                      child: PathfinderButton(
                        text: 'Sign In',
                        isLoading: _isLoading,
                        isSuccess: _isSuccess,
                        onPressed: _handleLogin,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 28),

                // Divider
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 1,
                        color: AppColors.fieldBorder,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'অথবা',
                        style: AppTextStyles.caption,
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 1,
                        color: AppColors.fieldBorder,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Google Sign In
                _GoogleSignInButton(
                  isLoading: _isGoogleLoading,
                  onPressed: _handleGoogleSignIn,
                ),
                const SizedBox(height: 32),

                // Create account link
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'অ্যাকাউন্ট নেই?  ',
                        style: AppTextStyles.bodySecondary.copyWith(fontSize: 15),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).pushReplacement(
                            PageRouteBuilder(
                              pageBuilder: (_, __, ___) =>
                                  const OnboardingWrapper(),
                              transitionsBuilder:
                                  (_, animation, __, child) {
                                return FadeTransition(
                                  opacity: animation,
                                  child: child,
                                );
                              },
                              transitionDuration:
                                  const Duration(milliseconds: 300),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'নতুন অ্যাকাউন্ট তৈরি করুন',
                            style: AppTextStyles.accentTextBold.copyWith(
                              fontSize: 14,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Google Sign-In Button
// ─────────────────────────────────────────────

class _GoogleSignInButton extends StatefulWidget {
  final bool isLoading;
  final VoidCallback onPressed;

  const _GoogleSignInButton({
    required this.isLoading,
    required this.onPressed,
  });

  @override
  State<_GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<_GoogleSignInButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          height: AppSizes.buttonHeight + 4,
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A), // Premium Dark
            borderRadius: BorderRadius.circular(AppSizes.borderRadiusButton),
            boxShadow: [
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
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Real Google G logo
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10), // 50% of 20 = 10 (perfect circle)
                          child: Image.asset(
                            'assets/images/googleIcon.png',
                            height: 20,
                            width: 20,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        'Google দিয়ে কন্টিনিউ করুন',
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          fontSize: 16,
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
      ),
    );
  }
}
