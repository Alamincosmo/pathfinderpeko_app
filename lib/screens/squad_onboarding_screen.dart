import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/squad_service.dart';
import '../logic/auth/auth_provider.dart';
import 'ocean_race_screen.dart';

class SquadOnboardingScreen extends StatefulWidget {
  const SquadOnboardingScreen({super.key});

  @override
  State<SquadOnboardingScreen> createState() => _SquadOnboardingScreenState();
}

class _SquadOnboardingScreenState extends State<SquadOnboardingScreen> {
  final TextEditingController _inviteCodeController = TextEditingController();
  bool _isLoading = false;
  String _loadingMessage = '';

  @override
  void dispose() {
    _inviteCodeController.dispose();
    super.dispose();
  }

  void _setLoading(bool loading, {String message = ''}) {
    if (!mounted) return;
    setState(() {
      _isLoading = loading;
      _loadingMessage = message;
    });
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(16),
      )
    );
  }

  Future<void> _createSquad() async {
    _setLoading(true, message: 'স্কোয়াড তৈরি হচ্ছে...');
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) {
      _setLoading(false);
      return;
    }

    try {
      final squadService = SquadService();
      final squadName = '${user.name.split(' ').first} এর স্কোয়াড'; 
      final squadId = await squadService.matchmakeAndCreateSquad(
        founderUid: user.uid,
        founderName: user.name,
        founderProfile: user.profile,
        founderStage: 1, 
        sessionCount7Days: 0,
        squadName: squadName,
        emblemId: 1,
        tier: 'Bronze',
      );

      _setLoading(false);

      if (squadId.isNotEmpty) {
        if (!mounted) return;
        await auth.refreshUser();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => OceanRaceScreen(squadId: squadId)),
        );
      } else {
        _showError('স্কোয়াড তৈরি করতে সমস্যা হয়েছে!');
      }
    } catch (e) {
      _setLoading(false);
      _showError('ত্রুটি: $e');
    }
  }

  Future<void> _joinSquadByCode() async {
    final code = _inviteCodeController.text.trim();
    if (code.isEmpty) {
      _showError('দয়া করে ইনভাইট কোড লিখুন!');
      return;
    }

    _setLoading(true, message: 'স্কোয়াডে জয়েন করা হচ্ছে...');
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) {
      _setLoading(false);
      return;
    }

    try {
      final squadService = SquadService();
      final squadId = await squadService.joinSquadByInviteCode(
        code: code,
        uid: user.uid,
        name: user.name,
        profile: user.profile,
        characterStage: 1,
      );

      _setLoading(false);

      if (squadId != null && squadId.isNotEmpty) {
        if (!mounted) return;
        await auth.refreshUser();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => OceanRaceScreen(squadId: squadId)),
        );
      } else {
        _showError('স্কোয়াড পূর্ণ হয়েছে অথবা কোডটি ভুল! আপনি নতুন স্কোয়াড তৈরি করুন বা অন্য স্কোয়াডে যোগ দিন।');
      }
    } catch (e) {
      _setLoading(false);
      _showError('স্কোয়াড পূর্ণ হয়েছে অথবা কোডটি ভুল!');
    }
  }

  Future<void> _joinRandomSquad() async {
    _setLoading(true, message: 'ফাঁকা স্কোয়াড খোঁজা হচ্ছে...');
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) {
      _setLoading(false);
      return;
    }

    try {
      final squadService = SquadService();
      // Simulate finding time for 3D progress bar UX
      await Future.delayed(const Duration(seconds: 2));

      final squadId = await squadService.joinRandomSquad(
        uid: user.uid,
        name: user.name,
        profile: user.profile,
        characterStage: 1, 
      );

      _setLoading(false);

      if (squadId != null) {
        if (!mounted) return;
        await auth.refreshUser();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => OceanRaceScreen(squadId: squadId)),
        );
      } else {
        _showError('দুঃখিত, কোনো ফাঁকা স্কোয়াড পাওয়া যায়নি। দয়া করে নিজের স্কোয়াড তৈরি করুন!');
      }
    } catch(e) {
      _setLoading(false);
      _showError('দুঃখিত, কোনো ফাঁকা স্কোয়াড পাওয়া যায়নি।');
    }
  }

  Widget _buildPrimary3DButton({
    required String label,
    required VoidCallback onPressed,
    required Color color,
    required Color shadowColor,
    required IconData icon,
  }) {
    // Implement Duolingo solid flat bottom shadow (4px offset)
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: shadowColor,
          borderRadius: BorderRadius.circular(12), // 12px radius constraint
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24), // Comfortable height ~56px
          margin: const EdgeInsets.only(bottom: 4), // 4px flat shadow exposed
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryButton({
    required String label,
    required VoidCallback onPressed,
    required Color color,
    required IconData icon,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20), // Smaller height ~48px
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12), // Consistent 12px radius
          border: Border.all(color: color.withValues(alpha: 0.25), width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTertiaryButton({
    required String label,
    required VoidCallback onPressed,
    required Color color,
  }) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20), // Even smaller visual weight
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F8E9), // Very light green background
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.groups_rounded, size: 80, color: Color(0xFF58CC02)), 
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'স্কোয়াডে যোগ দিন!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4B4B4B), // Eel
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'বন্ধুদের সাথে মিলে মিশে শেখার মজা উপভোগ করুন।',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16, 
                      color: Color(0xFF777777), // Secondary Gray
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 48),
                  
                  if (_isLoading)
                    Column(
                      children: [
                        Text(
                          _loadingMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF4B4B4B),
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          height: 20,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5E5E5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: const LinearProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF58CC02)),
                              backgroundColor: Colors.transparent,
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    // PRIMARY ACTION (Recommended)
                    _buildPrimary3DButton(
                      label: 'অন্য স্কোয়াডে যোগ দিন (Recom.)',
                      onPressed: _joinRandomSquad,
                      color: const Color(0xFF58CC02), // Duolingo Green
                      shadowColor: const Color(0xFF58A700), // Darker Green
                      icon: Icons.star_border_rounded, // Consistent rounded icon
                    ),
                    const SizedBox(height: 16),
                    
                    // SECONDARY ACTION (Create)
                    _buildSecondaryButton(
                      label: 'নতুন স্কোয়াড তৈরি করুন',
                      onPressed: _createSquad,
                      color: const Color(0xFF4B4B4B), // Eel (Neutral text)
                      icon: Icons.add_circle_outline_rounded, // Consistent rounded outline icon
                    ),
                    
                    const SizedBox(height: 32),
                    const Divider(color: Color(0xFFE5E5E5), thickness: 2),
                    const SizedBox(height: 32),

                    // TERTIARY ACTION (Join by code section)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _inviteCodeController,
                            decoration: InputDecoration(
                              hintText: 'স্কোয়াড কোড লিখো', // Updated as requested
                              filled: true,
                              fillColor: const Color(0xFFF7F7F7),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12), // 12px
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF4B4B4B)),
                          ),
                          const SizedBox(height: 12),
                          _buildTertiaryButton(
                            label: 'কোড দিয়ে জয়েন করো',
                            onPressed: _joinSquadByCode,
                            color: const Color(0xFF58A700), // Darker Green text
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
