import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/services/hive_service.dart';
import 'logic/auth/auth_provider.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/screens/home_preview_screen.dart';
import 'services/audio_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive only (no Firebase needed for preview)
  final hiveService = HiveService();
  await hiveService.init();

  // Initialize Audio
  AudioService.instance.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(hiveService: hiveService),
        ),
      ],
      child: const PathfinderApp(),
    ),
  );
}

class PathfinderApp extends StatelessWidget {
  const PathfinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pathfinder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0E15),
      ),
      home: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          if (authProvider.isAuthenticated) {
            return const HomePreviewScreen();
          }
          return const LoginScreen();
        },
      ),
    );
  }
}
