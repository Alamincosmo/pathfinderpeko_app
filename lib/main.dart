import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/services/hive_service.dart';
import 'logic/auth/auth_provider.dart';
import 'logic/squad_provider.dart';
import 'services/remote_config_service.dart';
import 'services/ship_config_service.dart';
import 'services/audio_service.dart';
import 'services/asset_sync_service.dart';
import 'theme/app_theme.dart';
import 'presentation/screens/splash/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize Hive
  final hiveService = HiveService();
  await hiveService.init();

  // Initialize Audio
  AudioService.instance.init();

  // Initialize Asset Sync
  await AssetSyncService.instance.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(hiveService: hiveService),
        ),
        ChangeNotifierProvider(
          create: (_) => RemoteConfigService(),
        ),
        ChangeNotifierProvider(
          create: (_) => ShipConfigService(), // jsDelivr + Hive, $0/month
        ),
        ChangeNotifierProvider(
          create: (_) => SquadProvider(),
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
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
