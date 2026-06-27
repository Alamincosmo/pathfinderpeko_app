import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/app_theme.dart';
import 'auth/login_screen.dart';
import 'onboarding/onboarding_wrapper.dart';
import 'package:provider/provider.dart';
import '../../logic/auth/auth_provider.dart';
import 'package:hive_flutter/hive_flutter.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5), // Off-white (Facebook style)
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // 1. Top Section (Lottie Animation)
            Expanded(
              flex: 5,
              child: Center(
                child: Animate(
                  effects: [
                    ScaleEffect(duration: 800.ms, curve: Curves.elasticOut),
                    FadeEffect(duration: 600.ms),
                  ],
                  child: Lottie.asset(
                    'assets/images/welcomePageCat.json',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),

            // 2. Bottom Content Section
            Expanded(
              flex: 4,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
                decoration: const BoxDecoration(
                  color: Colors.transparent, // Uses the Scaffold background
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Main Title
                    Text(
                      'অজানার সন্ধানে তোমার যাত্রা শুরু করো',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.heading1.copyWith(
                        color: const Color(0xFF333333), // Dark Gray
                        fontSize: 28,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                      ),
                    ).animate()
                     .fade(duration: 600.ms, delay: 200.ms)
                     .slideY(begin: 0.2, curve: Curves.easeOutQuad),
                    
                    const SizedBox(height: 12),
                    
                    // Subtitle
                    Text(
                      'খেলতে খেলতে শেখার এক নতুন জগৎ',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySecondary.copyWith(
                        color: const Color(0xFF777777), // Medium Gray
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ).animate()
                     .fade(duration: 600.ms, delay: 400.ms)
                     .slideY(begin: 0.2, curve: Curves.easeOutQuad),
                    
                    const Spacer(),

                    // Duolingo Style Primary Button (with Icon)
                    _Duolingo3DButton(
                      text: 'নতুন যাত্রা শুরু ',
                      icon: Icons.rocket_launch_rounded,
                      primaryColor: const Color(0xFF58CC02), // Duolingo Green
                      shadowColor: const Color(0xFF58A700), // Darker Green Shadow
                      textColor: Colors.white,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const OnboardingWrapper()),
                        );
                      },
                    ).animate()
                     .scale(duration: 500.ms, delay: 600.ms, curve: Curves.easeOutBack)
                     .then(delay: 2.seconds) // Wait before starting pulse
                     .shimmer(duration: 1500.ms, color: Colors.white.withValues(alpha: 0.4)),

                    const SizedBox(height: 16),

                    // Duolingo Style Secondary Button (Outline with Icon)
                    _Duolingo3DButton(
                      text: 'আগের যাত্রায় ফিরে যাও (Log In)',
                      icon: Icons.login_rounded,
                      primaryColor: Colors.white,
                      shadowColor: const Color(0xFFE5E5E5), // Light Gray Shadow
                      borderColor: const Color(0xFFE5E5E5),
                      textColor: const Color(0xFF1CB0F6), // Duolingo Blue Text
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                      },
                    ).animate()
                     .scale(duration: 500.ms, delay: 700.ms, curve: Curves.easeOutBack),
                    
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
            
        // Hard Reset Button at Top Right
        Positioned(
              top: 10,
              right: 10,
              child: IconButton(
                icon: const Icon(Icons.delete_forever, color: Colors.grey),
                tooltip: 'Clear All Data (Hard Reset)',
                onPressed: () async {
                  // Show confirmation dialog
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Hard Reset?'),
                      content: const Text('This will delete all local app data. Are you sure?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Yes, Delete', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  );

                  if (confirm == true && context.mounted) {
                    final authProvider = context.read<AuthProvider>();
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    await authProvider.signOut();
                    await Hive.box('userBox').clear(); // Clear entire box
                    scaffoldMessenger.showSnackBar(const SnackBar(content: Text('All local data cleared!')));
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Duolingo Style 3D Button Widget
// ─────────────────────────────────────────────

class _Duolingo3DButton extends StatefulWidget {
  final String text;
  final IconData icon;
  final Color primaryColor;
  final Color shadowColor;
  final Color textColor;
  final Color? borderColor;
  final VoidCallback onPressed;

  const _Duolingo3DButton({
    required this.text,
    required this.icon,
    required this.primaryColor,
    required this.shadowColor,
    required this.onPressed,
    this.textColor = Colors.white,
    this.borderColor,
  });

  @override
  State<_Duolingo3DButton> createState() => _Duolingo3DButtonState();
}

class _Duolingo3DButtonState extends State<_Duolingo3DButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool hasBorder = widget.borderColor != null;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        margin: EdgeInsets.only(top: _isPressed ? 4 : 0),
        height: 56,
        decoration: BoxDecoration(
          color: widget.primaryColor,
          borderRadius: BorderRadius.circular(16),
          border: hasBorder
              ? Border.all(color: widget.borderColor!, width: 2)
              : null,
          boxShadow: [
            if (!_isPressed)
              BoxShadow(
                color: widget.shadowColor,
                offset: const Offset(0, 4),
                blurRadius: 0,
              ),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                color: widget.textColor,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                widget.text,
                style: AppTextStyles.buttonText.copyWith(
                  color: widget.textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
