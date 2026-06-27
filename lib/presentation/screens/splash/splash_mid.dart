import 'package:flutter/material.dart';
import '../../../data/services/content_service.dart';
import '../../../../screens/welcome_screen.dart';

class SplashMid extends StatefulWidget {
  const SplashMid({super.key});

  @override
  State<SplashMid> createState() => _SplashMidState();
}

class _SplashMidState extends State<SplashMid> with SingleTickerProviderStateMixin {
  late final Map<String, dynamic> _contentData;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _contentData = ContentService.getContent();

    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );

    _fadeController.forward();
    _startTimer();
  }

  Future<void> _startTimer() async {
    await Future.delayed(const Duration(milliseconds: 3000));
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      );
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Widget _buildContentCard() {
    if (_contentData['type'] == 'wow_fact') {
      final data = _contentData['data'] as Map<String, String>;
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: const Color(0xFFF1F8E9), borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(data['hook']!.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF4CAF50), letterSpacing: 1)),
            const SizedBox(height: 12),
            Text("${data['emoji']}  ${data['fact']}", textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87, height: 1.4)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(border: Border.all(color: const Color(0xFF4CAF50)), borderRadius: BorderRadius.circular(20)),
              child: Text("📚 ${data['subject']}", style: const TextStyle(fontSize: 12, color: Color(0xFF4CAF50), fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
    } else {
      final data = _contentData['data'] as Map<String, String>;
      return Container(
        padding: const EdgeInsets.all(24),
        width: double.infinity,
        decoration: BoxDecoration(color: const Color(0xFFF1F8E9), borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(data['emoji']!, style: const TextStyle(fontSize: 40)),
            const SizedBox(height: 16),
            Text(data['line1']!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            Text(data['line2']!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: const Color(0xFF4CAF50).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(24)),
                      child: const Icon(Icons.school_rounded, size: 80, color: Color(0xFF4CAF50)),
                    ),
                    const SizedBox(height: 24),
                    const Text('PATHFINDER', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Color(0xFF4CAF50), letterSpacing: 2)),
                    const SizedBox(height: 8),
                    const Text('Learn. Play. Grow.', style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Center(child: _buildContentCard()),
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      width: MediaQuery.of(context).size.width * 0.5,
                      child: const LinearProgressIndicator(backgroundColor: Color(0xFFEEEEEE), color: Color(0xFF4CAF50)),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
