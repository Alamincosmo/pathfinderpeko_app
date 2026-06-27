import 'dart:convert';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'; // For Color
import '../models/subject_models.dart';
import '../data/models/ship_model.dart';

const _kDefaultSquadShips = '''
{
  "ships": [
    { "tier": 1, "rank": "D", "minXP": 2, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp" },
    { "tier": 2, "rank": "C", "minXP": 2000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp" },
    { "tier": 3, "rank": "B", "minXP": 6000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp" },
    { "tier": 4, "rank": "A", "minXP": 12000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp" },
    { "tier": 5, "rank": "S", "minXP": 18000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp" },
    { "tier": 7, "rank": "B", "minXP": 25500, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155185/ship_b_rank_1782155185187.png" },
    { "tier": 8, "rank": "B", "minXP": 40500, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155185/ship_b_rank_1782155185187.png" },
    { "tier": 9, "rank": "B", "minXP": 62000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155185/ship_b_rank_1782155185187.png" },
    { "tier": 10, "rank": "A", "minXP": 93000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155203/ship_a_rank_1782155203704.png" },
    { "tier": 11, "rank": "A", "minXP": 137000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155203/ship_a_rank_1782155203704.png" },
    { "tier": 12, "rank": "A", "minXP": 199000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155203/ship_a_rank_1782155203704.png" },
    { "tier": 13, "rank": "S", "minXP": 285000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155221/ship_s_rank_1782155221152.png" },
    { "tier": 14, "rank": "S", "minXP": 400000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155221/ship_s_rank_1782155221152.png" },
    { "tier": 15, "rank": "S+", "minXP": 560000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155221/ship_s_rank_1782155221152.png" }
  ]
}
''';

// ─────────────────────────────────────────────────
// Squad name categories served from Remote Config.
// Format: { "categories": [ { "emoji": "⚔️", "label": "লড়াকু", "names": ["দুরন্ত বাজপাখি", ...] } ] }
// ─────────────────────────────────────────────────
const _kDefaultSquadNames = '''
{
  "categories": [
    {
      "emoji": "⚔️",
      "label": "লড়াকু ও অ্যাগ্রেসিভ",
      "names": ["দুরন্ত বাজপাখি", "অদম্য যোদ্ধা", "নির্ভীক টাইটান", "প্রলয়ংকারী সেনা", "রণাঙ্গনের রাজা"]
    },
    {
      "emoji": "🧠",
      "label": "বুদ্ধিমান ও স্ট্র্যাটেজিক",
      "names": ["তীক্ষ্ণ মস্তিষ্ক", "মাস্টারমাইন্ড দল", "লজিক ব্রেকার্স", "পাজল মাস্টার্স", "স্ট্র্যাটেজি কিংস"]
    },
    {
      "emoji": "🚀",
      "label": "ফান ও চিল",
      "names": ["চিরকুট ফাইটার্স", "ব্যাকবেঞ্চার গ্যাং", "উইকেন্ড ওয়ারিয়র্স", "চিল পিল স্কোয়াড", "মজার ব্রিগেড"]
    },
    {
      "emoji": "🌌",
      "label": "রহস্যময় ও সাই-ফাই",
      "names": ["ছায়াপথ এক্সপ্লোরার", "কোয়ান্টাম রাইডার্স", "নিওন নিনজা", "অ্যাস্ট্রাল ট্রাভেলার্স", "গ্যালাক্সি গার্ডিয়ান"]
    }
  ]
}
''';

class RemoteConfigService extends ChangeNotifier {
  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  // Unified Subject Catalog
  List<SubjectMetadata> _subjectCatalog = [];
  List<SubjectMetadata> get subjectCatalog => _subjectCatalog;

  // Legacy buildings data mapping
  Map<String, dynamic> _buildingsData = {};

  // Game Assets
  String _pekoCoinUrl = "https://res.cloudinary.com/dpv4ufsra/image/upload/v1781540498/pekoCoin_gwqogg.webp";
  String get pekoCoinUrl => _pekoCoinUrl;

  String _oceanIslandUrl = "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782232547/webpXisland_ycqg79.webp";
  String get oceanIslandUrl => _oceanIslandUrl;

  String _oceanDiagonalWaveUrl = "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782232547/webpDangon_woce6h.webp";
  String get oceanDiagonalWaveUrl => _oceanDiagonalWaveUrl;

  String _oceanNormalWaveUrl = "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782232547/webp_sc5pyq.webp";
  String get oceanNormalWaveUrl => _oceanNormalWaveUrl;

  // Squad Names from Remote Config
  List<Map<String, dynamic>> _squadNameCategories = [];
  List<Map<String, dynamic>> get squadNameCategories => _squadNameCategories;

  // Squad Ships from Remote Config
  List<ShipModel> _squadShips = [];
  List<ShipModel> get squadShips => _squadShips;

  ShipModel getShipForXP(int xp) {
    if (_squadShips.isEmpty) {
      return ShipModel(tier: 1, rank: 'D', minXP: 0, url: '');
    }
    ShipModel current = _squadShips.first;
    for (var ship in _squadShips) {
      if (xp >= ship.requiredXp) {
        current = ship;
      } else {
        break;
      }
    }
    return current;
  }

  Future<void>? _initFuture;

  RemoteConfigService() {
    _initFuture = _init();
  }

  Future<void> ensureInitialized() async {
    if (_initFuture != null) {
      await _initFuture;
    }
  }

  Future<void> _init() async {
    try {
      // Set default values (used if internet is off or fetch fails)
      const defaultCatalog = {
        "Physics": {
          "id": "Physics",
          "displayName": "পদার্থবিজ্ঞান",
          "color": "#FF5733",
          "dataUrl": "https://raw.githubusercontent.com/Alamincosmo/SSC/main/Students/physics/content/physics.json",
          "spriteUrl": "assets/images/Spritesheet.webp",
          "order": 1,
          "dataVersion": 1,
          "spriteVersion": 1
        },
        "Chemistry": {
          "id": "Chemistry",
          "displayName": "রসায়ন",
          "color": "#9C27B0",
          "dataUrl": "https://raw.githubusercontent.com/Alamincosmo/SSC/main/Students/chemistry/content/chemistry.json",
          "spriteUrl": "assets/images/Spritesheet.webp",
          "order": 2,
          "dataVersion": 1,
          "spriteVersion": 1
        },
        "Bangla1st": {
          "id": "Bangla1st",
          "displayName": "বাংলা ১ম",
          "color": "#E91E63",
          "dataUrl": "https://raw.githubusercontent.com/Alamincosmo/SSC/main/Students/bangla/content/bangla1st.json",
          "spriteUrl": "assets/images/Spritesheet.webp",
          "order": 3,
          "dataVersion": 1,
          "spriteVersion": 1
        }
      };

      await _remoteConfig.setDefaults({
        "subject_catalog": jsonEncode(defaultCatalog),
        "buildings_data": "{}",
        "gameAssets": jsonEncode({
          "pekoCoin": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1781540498/pekoCoin_gwqogg.webp",
          "oceanIsland": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782232547/webpXisland_ycqg79.webp",
          "oceanDiagonalWave": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782232547/webpDangon_woce6h.webp",
          "oceanNormalWave": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782232547/webp_sc5pyq.webp"
        }),
        "squad_names": _kDefaultSquadNames,
        "squad_ships": _kDefaultSquadShips,
      });

      // Configure settings
      await _remoteConfig.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(minutes: 1),
        // IMPORTANT: Duration.zero is for dev/debug only.
        // In production with 10K users this exhausts Firebase's 500 req/day quota.
        minimumFetchInterval: kDebugMode ? Duration.zero : const Duration(hours: 12),
      ));

      // Fetch and activate
      await _remoteConfig.fetchAndActivate();

      // Parse JSON
      _parseCatalog();

      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print("Remote Config Error: $e");
      // Fallback to defaults
      _parseCatalog();
      _isInitialized = true;
      notifyListeners();
    }
  }

  void _parseCatalog() {
    try {
      final rawData = jsonDecode(_remoteConfig.getString("subject_catalog")) as Map<String, dynamic>;
      _subjectCatalog = [];
      
      rawData.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          _subjectCatalog.add(SubjectMetadata.fromMap(value));
        } else if (value is String) {
          // Legacy format fallback: { "Physics": "https://..." }
          _subjectCatalog.add(SubjectMetadata(
            id: key,
            displayName: key, // Fallback display name
            color: const Color(0xFF58CC02),
            dataUrl: value,
            spriteUrl: "assets/images/Spritesheet.webp",
            order: 99,
          ));
        }
      });
      _subjectCatalog.sort((a, b) => a.order.compareTo(b.order));
    } catch (e) {
      if (kDebugMode) print("subject_catalog parse error: $e");
    }

    try {
      final rawBuildings = jsonDecode(_remoteConfig.getString("buildings_data"));
      if (rawBuildings is Map<String, dynamic>) {
        _buildingsData = rawBuildings;
      }
    } catch (e) {
      if (kDebugMode) print("buildings_data parse error: $e");
    }

    try {
      final rawAssets = jsonDecode(_remoteConfig.getString("gameAssets"));
      if (rawAssets is Map<String, dynamic>) {
        if (rawAssets.containsKey('pekoCoin')) {
          _pekoCoinUrl = rawAssets['pekoCoin'];
        }
        if (rawAssets.containsKey('oceanIsland')) {
          _oceanIslandUrl = rawAssets['oceanIsland'];
        }
        if (rawAssets.containsKey('oceanDiagonalWave')) {
          _oceanDiagonalWaveUrl = rawAssets['oceanDiagonalWave'];
        }
        if (rawAssets.containsKey('oceanNormalWave')) {
          _oceanNormalWaveUrl = rawAssets['oceanNormalWave'];
        }
      }
    } catch (e) {
      if (kDebugMode) print("gameAssets parse error: $e");
    }

    // Parse squad_names
    try {
      final raw = jsonDecode(_remoteConfig.getString("squad_names"));
      if (raw is Map<String, dynamic>) {
        final cats = raw['categories'] as List<dynamic>?;
        if (cats != null) {
          _squadNameCategories = cats.map((e) => e as Map<String, dynamic>).toList();
        }
      }
    } catch (e) {
      if (kDebugMode) print("squad_names parse error: $e");
      // Fallback: parse the hardcoded default
      try {
        final raw = jsonDecode(_kDefaultSquadNames) as Map<String, dynamic>;
        _squadNameCategories = (raw['categories'] as List<dynamic>)
            .map((e) => e as Map<String, dynamic>)
            .toList();
      } catch (_) {}
    }

    // Parse squad_ships
    try {
      final rawStr = _remoteConfig.getString("squad_ships");
      final rawMap = jsonDecode(rawStr) as Map<String, dynamic>;
      final rawList = rawMap['ships'] as List<dynamic>;
      _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
      // Sort by required XP to be safe
      _squadShips.sort((a, b) => a.requiredXp.compareTo(b.requiredXp));
    } catch (e) {
      if (kDebugMode) print("squad_ships parse error: $e");
      try {
        final rawMap = jsonDecode(_kDefaultSquadShips) as Map<String, dynamic>;
        final rawList = rawMap['ships'] as List<dynamic>;
        _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
        _squadShips.sort((a, b) => a.requiredXp.compareTo(b.requiredXp));
      } catch (_) {}
    }
  }

  /// Get specific subject metadata with fuzzy matching
  SubjectMetadata? getSubject(String subjectId) {
    try {
      final idLower = subjectId.toLowerCase();
      return _subjectCatalog.firstWhere((s) {
        final sIdLower = s.id.toLowerCase();
        if (sIdLower == idLower) return true;
        // Fuzzy matches for legacy IDs
        if (idLower == 'bangla' && (sIdLower == 'bangla1st' || sIdLower == 'banglaone')) return true;
        if (idLower == 'english' && (sIdLower == 'english1st' || sIdLower == 'englishone')) return true;
        return false;
      });
    } catch (_) {
      return null;
    }
  }

  /// Backward compatible helper
  String getSubjectDataUrl(String subjectId) {
    final s = getSubject(subjectId);
    return s?.dataUrl ?? 'https://raw.githubusercontent.com/Alamincosmo/SSC/main/Students/physics/content/physics.json';
  }

  /// Sprite fallback with buildings_data overriding
  String getBuildingSpriteUrl(String subject, int level) {
    try {
      final subjectLower = subject.toLowerCase();
      for (var key in _buildingsData.keys) {
        final keyLower = key.toLowerCase();
        if (keyLower == subjectLower || 
           (subjectLower == 'bangla' && keyLower.startsWith('bangla1')) ||
           (subjectLower == 'english' && keyLower.startsWith('english1'))) {
           
           final levelsMap = _buildingsData[key];
           if (levelsMap is Map) {
             if (levelsMap.containsKey(level.toString())) {
               return levelsMap[level.toString()] as String;
             }
           }
        }
      }
    } catch (_) {}

    final s = getSubject(subject);
    return s?.spriteUrl ?? "assets/images/Spritesheet.webp";
  }
}
