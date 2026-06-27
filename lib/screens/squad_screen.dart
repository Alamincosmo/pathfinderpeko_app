import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../logic/auth/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import 'ocean_race_screen.dart'; // For navigation
import 'squad_onboarding_screen.dart';

class SquadScreen extends StatefulWidget {
  const SquadScreen({super.key});

  @override
  State<SquadScreen> createState() => _SquadScreenState();
}

class _SquadScreenState extends State<SquadScreen> {
  bool _isSyncing = false;

  Future<void> _syncSquadStatus() async {
    setState(() => _isSyncing = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.currentUser;
      if (user != null) {
        // Force fetch from Firestore to check if squadId exists
        final fs = FirestoreService();
        final updatedUser = await fs.getUser(user.uid);
        
        if (updatedUser != null && updatedUser.squadId != null) {
          // Update Hive locally so it stays saved
          await authProvider.hiveService.saveUser(updatedUser);
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('আপনার স্কোয়াড পাওয়া গেছে! (Squad found!)'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('কোনো স্কোয়াড পাওয়া যায়নি। (No squad found.)'),
                backgroundColor: Colors.redAccent,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: Colors.black87,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (user.squadId == null || user.squadId!.isEmpty) {
      return const SquadOnboardingScreen();
    }

    // Direct Race View (Seamless entry)
    return OceanRaceScreen(squadId: user.squadId!);
  }
}