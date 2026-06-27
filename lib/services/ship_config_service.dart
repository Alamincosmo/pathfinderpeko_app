import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;

// ═══════════════════════════════════════════════════
// ShipConfig — parsed from jsDelivr JSON
// ═══════════════════════════════════════════════════
class ShipConfig {
  final int level;
  final String name;
  final int needXP;
  final String assetKey;

  const ShipConfig({
    required this.level,
    required this.name,
    required this.needXP,
    required this.assetKey,
  });

  factory ShipConfig.fromMap(Map<String, dynamic> map) {
    return ShipConfig(
      level: map['level'] ?? 1,
      name: map['name'] ?? '',
      needXP: map['needXP'] ?? 0,
      assetKey: map['assetKey'] ?? 'ship_d',
    );
  }
}

// ═══════════════════════════════════════════════════
// ShipConfigService — jsDelivr + Hive Cache
//
// COST: $0/month (jsDelivr is free CDN)
// Fetches ship_config.json from GitHub via jsDelivr once per day.
// Falls back to Hive cache if network unavailable.
// Uses version key to avoid unnecessary re-downloads.
//
// HOW IT WORKS:
// 1. App starts → check Hive for cached config + version
// 2. Fetch JSON from jsDelivr → compare version
// 3. If version changed → update Hive cache
// 4. All ship level lookups are done locally (0ms, no network)
// ═══════════════════════════════════════════════════
class ShipConfigService extends ChangeNotifier {
  static const String _jsDelivrUrl =
      'https://cdn.jsdelivr.net/gh/Alamincosmo/SSC@main/config/ship_config.json';

  static const String _hiveBox = 'ship_config_cache';
  static const String _hiveKeyData = 'ship_data';
  static const String _hiveKeyVersion = 'ship_version';
  static const String _hiveKeyFetchedAt = 'ship_fetched_at';

  // Cloudinary URL map — change URL here, never in Firestore
  // assetKey → Cloudinary URL
  static const Map<String, String> _assetUrls = {
    'ship_d': 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp',
    'ship_c': 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp',
    'ship_b': 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155185/ship_b_rank_1782155185187.png',
    'ship_a': 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155203/ship_a_rank_1782155203704.png',
    'ship_s': 'https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155221/ship_s_rank_1782155221152.png',
  };

  List<ShipConfig> _ships = [];
  bool _isLoaded = false;
  int _cachedVersion = 0;

  List<ShipConfig> get ships => _ships;
  bool get isLoaded => _isLoaded;

  ShipConfigService() {
    _loadFromHiveThenRefresh();
  }

  /// Step 1: Show cached data instantly, then check for updates in background.
  Future<void> _loadFromHiveThenRefresh() async {
    await _loadFromHive();   // instant (0ms)
    await _fetchFromNetwork(); // background
  }

  /// Load ship config from Hive local cache (0ms, no network).
  Future<void> _loadFromHive() async {
    try {
      final box = await Hive.openBox(_hiveBox);
      final raw = box.get(_hiveKeyData);
      _cachedVersion = box.get(_hiveKeyVersion, defaultValue: 0) as int;
      if (raw != null) {
        final list = (jsonDecode(raw as String) as List<dynamic>);
        _ships = list.map((e) => ShipConfig.fromMap(e as Map<String, dynamic>)).toList();
        _ships.sort((a, b) => a.needXP.compareTo(b.needXP));
        _isLoaded = true;
        notifyListeners();
        if (kDebugMode) print('[ShipConfigService] Loaded ${_ships.length} ships from Hive cache.');
      }
    } catch (e) {
      if (kDebugMode) print('[ShipConfigService] Hive load error: $e');
    }
  }

  /// Fetch from jsDelivr CDN. Only updates if version changed or daily refresh needed.
  Future<void> _fetchFromNetwork() async {
    try {
      final box = await Hive.openBox(_hiveBox);
      final lastFetchedAt = box.get(_hiveKeyFetchedAt) as String?;

      // Skip if fetched within the last 12 hours
      if (lastFetchedAt != null) {
        final last = DateTime.tryParse(lastFetchedAt);
        if (last != null && DateTime.now().difference(last).inHours < 12) {
          if (kDebugMode) print('[ShipConfigService] Cache fresh, skipping network fetch.');
          return;
        }
      }

      final response = await http.get(
        Uri.parse(_jsDelivrUrl),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final remoteVersion = json['version'] as int? ?? 1;

        // Only parse and update if version is newer
        if (remoteVersion > _cachedVersion || _ships.isEmpty) {
          final rawList = json['ships'] as List<dynamic>;
          _ships = rawList.map((e) => ShipConfig.fromMap(e as Map<String, dynamic>)).toList();
          _ships.sort((a, b) => a.needXP.compareTo(b.needXP));

          // Save to Hive
          await box.put(_hiveKeyData, jsonEncode(rawList));
          await box.put(_hiveKeyVersion, remoteVersion);
          _cachedVersion = remoteVersion;
          if (kDebugMode) print('[ShipConfigService] Updated to version $remoteVersion with ${_ships.length} ships.');
        }

        // Always update last fetched time
        await box.put(_hiveKeyFetchedAt, DateTime.now().toIso8601String());
        _isLoaded = true;
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) print('[ShipConfigService] Network fetch failed (using cache): $e');
      // Fallback to hardcoded defaults if even Hive is empty
      if (_ships.isEmpty) {
        _loadDefaults();
      }
    }
  }

  /// Hardcoded fallback — used only if network AND Hive both fail (e.g. fresh install offline).
  void _loadDefaults() {
    _ships = [
      const ShipConfig(level: 1, name: 'ডিঙি নৌকা', needXP: 0, assetKey: 'ship_d'),
      const ShipConfig(level: 2, name: 'পালতোলা নৌকা', needXP: 2000, assetKey: 'ship_c'),
      const ShipConfig(level: 3, name: 'যাত্রীবাহী নৌকা', needXP: 6000, assetKey: 'ship_b'),
      const ShipConfig(level: 4, name: 'রণতরী', needXP: 12000, assetKey: 'ship_a'),
      const ShipConfig(level: 5, name: 'কিংবদন্তি জাহাজ', needXP: 25000, assetKey: 'ship_s'),
    ];
    _isLoaded = true;
    notifyListeners();
    if (kDebugMode) print('[ShipConfigService] Using hardcoded defaults.');
  }

  // ─────────────────────────────────────────────────
  // PUBLIC API
  // ─────────────────────────────────────────────────

  /// Returns the ship level (1-N) for a given totalLifetimeXP.
  /// This runs CLIENT-SIDE with 0ms latency — no network, no Firestore.
  int getShipLevel(int totalXP) {
    if (_ships.isEmpty) return 1;
    int level = 1;
    for (final ship in _ships) {
      if (totalXP >= ship.needXP) {
        level = ship.level;
      } else {
        break;
      }
    }
    return level;
  }

  /// Returns the ShipConfig for a given level number.
  ShipConfig? getShipByLevel(int level) {
    try {
      return _ships.firstWhere((s) => s.level == level);
    } catch (_) {
      return _ships.isNotEmpty ? _ships.first : null;
    }
  }

  /// Resolves the actual image URL from assetKey.
  /// Cloudinary URLs are in this service only — never stored in Firestore.
  String getImageUrl(String assetKey) {
    return _assetUrls[assetKey] ?? _assetUrls['ship_d']!;
  }

  /// Convenience: get image URL directly from ship level.
  String getImageUrlForLevel(int level) {
    final ship = getShipByLevel(level);
    if (ship == null) return _assetUrls['ship_d']!;
    return getImageUrl(ship.assetKey);
  }

  /// Check if XP crosses a new ship level threshold.
  /// Returns new level if upgraded, null otherwise.
  int? checkUpgrade({required int oldXP, required int newXP}) {
    final oldLevel = getShipLevel(oldXP);
    final newLevel = getShipLevel(newXP);
    return newLevel > oldLevel ? newLevel : null;
  }
}
