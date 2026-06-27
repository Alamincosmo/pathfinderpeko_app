import 'package:flutter/material.dart';
import '../../../../screens/welcome_screen.dart';

class SplashLite extends StatefulWidget {
  const SplashLite({super.key});

  @override
  State<SplashLite> createState() => _SplashLiteState();
}

class _SplashLiteState extends State<SplashLite> {
  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  Future<void> _startTimer() async {
    await Future.delayed(const Duration(milliseconds: 2000));
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 4,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.school_rounded, size: 80, color: Color(0xFF4CAF50)),
                  ),
                  const SizedBox(height: 24),
                  const Text('PATHFINDER', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Color(0xFF4CAF50), letterSpacing: 2)),
                  const SizedBox(height: 8),
                  const Text('Learn. Play. Grow.', style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            Expanded(flex: 4, child: Container()),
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
    );
  }
}
