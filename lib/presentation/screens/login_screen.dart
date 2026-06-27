import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../logic/auth/auth_provider.dart';
import '../../services/remote_config_service.dart';
import 'home_preview_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  
  // Track selected subjects
  final List<String> _selectedSubjectIds = [];

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    // Navigate to Home if already authenticated
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (authProvider.isAuthenticated) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomePreviewScreen()),
        );
      }
    });

    return Scaffold(
      backgroundColor: Colors.white, // Bright White Theme
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 60),
                // Title
                const Text(
                  'PATHFINDER',
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF58CC02), // Duolingo Green
                    letterSpacing: 3.0,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Learn. Play. Grow.',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFAFAFAF), // Light gray text
                  ),
                ),
                const SizedBox(height: 60),
                
                // Name Input
                _buildTextField(
                  controller: _nameController,
                  hintText: 'Enter your name',
                  icon: Icons.person_rounded,
                ),
                const SizedBox(height: 16),
                
                // Age Input
                _buildTextField(
                  controller: _ageController,
                  hintText: 'Enter your age',
                  icon: Icons.cake_rounded,
                  isNumber: true,
                ),
                const SizedBox(height: 24),
                
                // Subject Selection
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Select Subjects',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF777777),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildSubjectSelection(),
                
                const SizedBox(height: 40),
                
                // Action Button
                if (authProvider.isLoading)
                  const CircularProgressIndicator(color: Color(0xFF58CC02))
                else
                  _DuolingoButton(
                    text: 'START DEMO',
                    onPressed: () async {
                      if (_selectedSubjectIds.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please select at least one subject')),
                        );
                        return;
                      }
                      final name = _nameController.text.trim();
                      final age = int.tryParse(_ageController.text.trim()) ?? 15;
                      await authProvider.demoSignIn(name, age, _selectedSubjectIds);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectSelection() {
    return Consumer<RemoteConfigService>(
      builder: (context, remoteConfig, child) {
        if (!remoteConfig.isInitialized) {
          return const CircularProgressIndicator();
        }

        final subjects = remoteConfig.subjectCatalog;
        
        return Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: subjects.map((subject) {
            final isSelected = _selectedSubjectIds.contains(subject.id);
            return ChoiceChip(
              label: Text(
                subject.displayName,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontFamily: 'Hind Siliguri',
                ),
              ),
              selected: isSelected,
              selectedColor: subject.color,
              backgroundColor: Colors.grey[200],
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedSubjectIds.add(subject.id);
                  } else {
                    _selectedSubjectIds.remove(subject.id);
                  }
                });
              },
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool isNumber = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
      ),
      child: TextField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF4B4B4B),
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            color: Color(0xFFAFAFAF),
            fontWeight: FontWeight.bold,
          ),
          prefixIcon: Icon(icon, color: const Color(0xFFAFAFAF)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}

class _DuolingoButton extends StatefulWidget {
  final String text;
  final VoidCallback onPressed;

  const _DuolingoButton({required this.text, required this.onPressed});

  @override
  State<_DuolingoButton> createState() => _DuolingoButtonState();
}

class _DuolingoButtonState extends State<_DuolingoButton> {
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        margin: EdgeInsets.only(top: _isPressed ? 6.0 : 0.0), // Pressing effect
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFF58CC02), // Vibrant Green
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            if (!_isPressed)
              const BoxShadow(
                color: Color(0xFF58A700), // Darker green bottom edge (3D effect)
                offset: Offset(0, 6),
              ),
          ],
        ),
        child: Center(
          child: Text(
            widget.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}
