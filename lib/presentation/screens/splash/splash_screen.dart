import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../screens/welcome_screen.dart';
import '../../../../screens/home_preview_screen.dart';
import '../../../../logic/auth/auth_provider.dart';
import '../../../theme/app_theme.dart';
import 'package:provider/provider.dart';
import '../../../services/remote_config_service.dart';
import '../../../services/asset_sync_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final List<String> _tips = [
    "ব্রেইন প্রতিদিন প্রায় ৭০ হাজার চিন্তা করে!",
    "হার না মানাটাই আসল জয়!",
    "ভুল থেকেই মানুষ নতুন কিছু শেখে!",
    "একটু অপেক্ষা করো, নতুন জগৎ তৈরি হচ্ছে...",
    "যে কোনো সমস্যার সমাধান আছে!",
  ];

  int _currentTipIndex = 0;
  Timer? _tipTimer;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String _downloadStatus = "একটু অপেক্ষা করো, নতুন জগৎ তৈরি হচ্ছে...";

  @override
  void initState() {
    super.initState();
    // Cycle through tips every 1.5 seconds
    _tipTimer = Timer.periodic(const Duration(milliseconds: 1500), (timer) {
      if (mounted && !_isDownloading) {
        setState(() {
          _currentTipIndex = (_currentTipIndex + 1) % _tips.length;
        });
      }
    });

    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      // 1. Wait for minimum splash time so it doesn't flash too fast
      final minSplashDelay = Future.delayed(const Duration(milliseconds: 2000));
      
      // 2. Await Remote Config
      final remoteConfig = context.read<RemoteConfigService>();
      await remoteConfig.ensureInitialized();

      // 3. Check for Sprite updates
      final pendingSprites = await AssetSyncService.instance.getPendingSpriteUpdates(remoteConfig.subjectCatalog);

      if (pendingSprites.isNotEmpty && mounted) {
        setState(() {
          _isDownloading = true;
          _downloadStatus = "গেম আপডেট হচ্ছে...";
        });

        await AssetSyncService.instance.downloadSprites(
          pendingSprites,
          onProgress: (p) {
            if (mounted) {
              setState(() {
                _downloadProgress = p;
              });
            }
          },
        );
      }

      await minSplashDelay;

      if (mounted) {
        final authProvider = context.read<AuthProvider>();
        final isLoggedIn = authProvider.currentUser != null;
        final targetScreen = isLoggedIn ? const HomePreviewScreen() : const WelcomeScreen();

        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => targetScreen,
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      }
    } catch (e) {
      debugPrint("Initialization Error: $e");
      // Proceed anyway
      if (mounted) {
        final authProvider = context.read<AuthProvider>();
        final isLoggedIn = authProvider.currentUser != null;
        final targetScreen = isLoggedIn ? const HomePreviewScreen() : const WelcomeScreen();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => targetScreen),
        );
      }
    }
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              
              // 1. Robot Lottie Animation
              SizedBox(
                height: 250,
                child: Animate(
                  effects: [
                    ScaleEffect(duration: 800.ms, curve: Curves.elasticOut),
                    FadeEffect(duration: 600.ms),
                  ],
                  child: Lottie.asset(
                    'assets/images/robot.json',
                    fit: BoxFit.contain,
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // 2. Download Progress or Tips
              SizedBox(
                height: 80,
                child: _isDownloading
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _downloadStatus,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: _downloadProgress,
                              minHeight: 12,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${(_downloadProgress * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade600,
                            ),
                          )
                        ],
                      )
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        transitionBuilder: (Widget child, Animation<double> animation) {
                          return SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0.0, 0.5),
                              end: Offset.zero,
                            ).animate(animation),
                            child: FadeTransition(opacity: animation, child: child),
                          );
                        },
                        child: Text(
                          _tips[_currentTipIndex],
                          key: ValueKey<int>(_currentTipIndex),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
              ),

              const Spacer(),

              // 3. Gamified 3D Progress Bar
              const _GamifiedProgressBar().animate().fade(duration: 600.ms, delay: 400.ms),
              
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Gamified 3D Progress Bar
// ─────────────────────────────────────────────

class _GamifiedProgressBar extends StatefulWidget {
  const _GamifiedProgressBar();

  @override
  State<_GamifiedProgressBar> createState() => _GamifiedProgressBarState();
}

class _GamifiedProgressBarState extends State<_GamifiedProgressBar> with SingleTickerProviderStateMixin {
  late AnimationController _progressController;

  @override
  void initState() {
    super.initState();
    // Simulate loading over 4 seconds
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..forward();
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progressController,
      builder: (context, child) {
        // We use an easing curve to make the progress look realistic (fast then slow)
        final double progress = Curves.easeOutQuart.transform(_progressController.value);
        
        return Container(
          height: 24,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFE5E5E5), // Light Gray Track
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              // The 3D Fill
              FractionallySizedBox(
                widthFactor: max(0.05, progress), // Keep a tiny bit visible at start
                alignment: Alignment.centerLeft,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF58CC02), // Duolingo Bright Green
                    borderRadius: BorderRadius.circular(12),
                    border: const Border(
                      bottom: BorderSide(
                        color: Color(0xFF58A700), // Darker Green Shadow for 3D effect
                        width: 4,
                      ),
                    ),
                  ),
                  // Shine effect on the progress bar
                  child: Container(
                    margin: const EdgeInsets.only(top: 2, left: 6, right: 6, bottom: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
