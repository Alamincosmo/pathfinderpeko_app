import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:system_info2/system_info2.dart';

enum Tier { lite, mid, premium }

class DeviceTierService {
  static final DeviceTierService _instance = DeviceTierService._internal();
  factory DeviceTierService() => _instance;
  DeviceTierService._internal();

  static Tier _currentTier = Tier.lite; // Default to lowest for safety
  static Tier get currentTier => _currentTier;

  static bool _isInitialized = false;

  Future<void> detectTier() async {
    if (_isInitialized) return;

    try {
      int sdkInt = 30; // Default assumed high
      int ramMB = 4096; // Default assumed high

      // 1. Detect RAM
      try {
        final int ramBytes = SysInfo.getTotalPhysicalMemory();
        ramMB = ramBytes ~/ (1024 * 1024);
      } catch (e) {
        debugPrint("Failed to get RAM via system_info2: $e");
        // Fallback or leave as assumed
      }

      // 2. Detect Android SDK (if on Android)
      if (!kIsWeb && Platform.isAndroid) {
        try {
          final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
          final AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
          sdkInt = androidInfo.version.sdkInt;
        } catch (e) {
          debugPrint("Failed to get Android SDK: $e");
        }
      }

      // 3. Classification Logic
      if (ramMB < 2048 || sdkInt < 26) {
        // TIER 1 - LOW END (RAM < 2GB OR Android < 8)
        _currentTier = Tier.lite;
      } else if (ramMB < 4096 || sdkInt <= 29) {
        // TIER 2 - MID RANGE (2GB <= RAM < 4GB OR Android 8, 9, 10)
        _currentTier = Tier.mid;
      } else {
        // TIER 3 - HIGH END (RAM >= 4GB AND Android >= 11)
        _currentTier = Tier.premium;
      }

      debugPrint("📱 Device Detected -> RAM: ${ramMB}MB | SDK: $sdkInt");
      debugPrint("🚀 Assigned Tier: ${_currentTier.name.toUpperCase()}");

    } catch (e) {
      debugPrint("Critical Error in Device Detection. Defaulting to TIER 1. Error: $e");
      _currentTier = Tier.lite; // Safest fallback
    } finally {
      _isInitialized = true;
    }
  }
}
