# Analysis: Ship Model & Remote Config Service Updates

## Executive Summary
This report analyzes the changes required to support a new JSON structure for the squad ships data coming from Firebase Remote Config. 

The new JSON structure is:
```json
{ 
  "ships": [ 
    { "tier": 1, "rank": "D", "minXP": 0, "url": "..." } 
  ] 
}
```

This structure is a map containing a `"ships"` key (instead of a top-level list) and replaces several field names:
* `id` and `name` are removed from the JSON schema.
* `tier` (int) is introduced.
* `required_xp` is replaced by `minXP` (int).
* `image_url` is replaced by `url` (string).

To parse this structure, we recommend updating **`ShipModel`** and **`RemoteConfigService`** using a **Compatibility-First Approach**. This approach maps the new JSON properties to the model's new internal fields while providing backward-compatible getters for old properties (`id`, `name`, `requiredXp`, `imageUrl`). This prevents breaking references in UI files like `lib/screens/ocean_race_screen.dart` and `lib/screens/squad_details_screen.dart`, and keeps localized ship names clean.

---

## Current Implementation Analysis

### 1. `lib/data/models/ship_model.dart`
* **Current fields**: `id`, `name`, `rank`, `requiredXp`, `imageUrl`.
* **Current parser**: `ShipModel.fromMap` expects flat keys `id`, `name`, `rank`, `required_xp`, `image_url`.
* **Problem**: The new JSON structure drops `id` and `name`, and renames `required_xp` -> `minXP` and `image_url` -> `url`.

### 2. `lib/services/remote_config_service.dart`
* **Current fallback**: `_kDefaultSquadShips` is a raw JSON string of a list.
* **Current parser**: `_parseCatalog()` decodes the JSON directly to `List<dynamic>` and maps `ShipModel.fromMap`.
* **Current lookup**: `getShipForXP(int xp)` relies on `ship.requiredXp` to find the highest-tier ship where the user's XP is greater than or equal to the required XP.

### 3. `lib/screens/ocean_race_screen.dart`
* **Current usage**: Fetches the ship using `remoteConfig.getShipForXP(squad.totalLifetimeXP)` and references `ship.imageUrl` inside `Image.network`.

### 4. `lib/screens/squad_details_screen.dart`
* **Current usage**: Fetches the ship and references `ship.imageUrl`, `ship.name`, and `ship.rank`.

---

## Recommendations & Code Modifications

### Approach A: Compatibility-First (Highly Recommended)
We redefine the fields in `ShipModel` to match the new schema but retain getters for the old names. Localized ship names are mapped statically by `tier`. This makes the change **zero-touch** for the UI rendering and lookup files.

#### 1. Modifications to `lib/data/models/ship_model.dart`
Replace the entire file with:
```dart
class ShipModel {
  final int tier;
  final String rank; // e.g., 'D', 'C', 'B', 'A', 'S'
  final int minXP;
  final String url;

  ShipModel({
    required this.tier,
    required this.rank,
    required this.minXP,
    required this.url,
  });

  // Getter compatibility layer to prevent breaking existing screens/services
  String get id => 'ship_$tier';
  String get imageUrl => url;
  int get requiredXp => minXP;
  String get name => _getShipName(tier);

  factory ShipModel.fromMap(Map<String, dynamic> map) {
    return ShipModel(
      tier: map['tier'] ?? 1,
      rank: map['rank'] ?? 'D',
      minXP: map['minXP'] ?? 0,
      url: map['url'] ?? '',
    );
  }

  // Restores original Bengali ship names based on tier
  static String _getShipName(int tier) {
    switch (tier) {
      case 1: return 'ভাঙা ডিঙ্গি';
      case 2: return 'পুরনো কাঠের নৌকা';
      case 3: return 'রঙিন পাল-তোলা নাও';
      case 4: return 'সন্ধ্যার ট্রলার';
      case 5: return 'বাতাসের বাহন';
      case 6: return 'নদীর রাজকুমার';
      case 7: return 'ঝড়ের পথিক';
      case 8: return 'নীল তরঙ্গ';
      case 9: return 'সাহসী অভিযাত্রী';
      case 10: return 'সোনালি গ্যালিয়ন';
      case 11: return 'বজ্রকণ্ঠ রণতরী';
      case 12: return 'মহাসাগরের সম্রাট';
      case 13: return 'মিথিক সী-ড্রাগন';
      case 14: return 'ঈশ্বরের রথ';
      case 15: return 'পেকো-স্টারশিপ';
      default: return 'টায়ার $tier জাহাজ';
    }
  }
}
```

#### 2. Modifications to `lib/services/remote_config_service.dart`

##### A. Update the Default Fallback JSON (`_kDefaultSquadShips`)
Replace the list with the new object containing `"ships"`:
```dart
const _kDefaultSquadShips = '''
{
  "ships": [
    { "tier": 1, "rank": "D", "minXP": 0, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155148/ship_d_rank_1782155148726.png" },
    { "tier": 2, "rank": "D", "minXP": 800, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155148/ship_d_rank_1782155148726.png" },
    { "tier": 3, "rank": "C", "minXP": 2300, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155167/ship_c_rank_1782155167320.png" },
    { "tier": 4, "rank": "C", "minXP": 4900, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155167/ship_c_rank_1782155167320.png" },
    { "tier": 5, "rank": "C", "minXP": 9000, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155167/ship_c_rank_1782155167320.png" },
    { "tier": 6, "rank": "C", "minXP": 15500, "url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155167/ship_c_rank_1782155167320.png" },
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
```

##### B. Update `getShipForXP(int xp)`
Update the method to use the new fields:
```dart
  ShipModel getShipForXP(int xp) {
    if (_squadShips.isEmpty) {
      return ShipModel(tier: 1, rank: 'D', minXP: 0, url: '');
    }
    ShipModel current = _squadShips.first;
    for (var ship in _squadShips) {
      if (xp >= ship.minXP) {
        current = ship;
      } else {
        break;
      }
    }
    return current;
  }
```

##### C. Update parsing in `_parseCatalog()`
Update lines 243-257 to:
```dart
    // Parse squad_ships
    try {
      final rawStr = _remoteConfig.getString("squad_ships");
      final rawMap = jsonDecode(rawStr) as Map<String, dynamic>;
      final rawList = rawMap['ships'] as List<dynamic>;
      _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
      // Sort by minXP to be safe
      _squadShips.sort((a, b) => a.minXP.compareTo(b.minXP));
    } catch (e) {
      if (kDebugMode) print("squad_ships parse error: $e");
      try {
        final rawMap = jsonDecode(_kDefaultSquadShips) as Map<String, dynamic>;
        final rawList = rawMap['ships'] as List<dynamic>;
        _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
        _squadShips.sort((a, b) => a.minXP.compareTo(b.minXP));
      } catch (_) {}
    }
```

#### 3. Modifications to `lib/screens/ocean_race_screen.dart`
**None.** With Approach A, the getters on `ShipModel` (`imageUrl`) completely satisfy this file's needs.

---

### Approach B: Full Schema Migration (Strict Fields)
If legacy getters are undesired, you can delete them and update all UI files directly.

#### 1. Modifications to `lib/data/models/ship_model.dart`
Remove the getter fields. `ShipModel` only defines `tier`, `rank`, `minXP`, and `url`.

#### 2. Modifications to `lib/screens/ocean_race_screen.dart`
In `_buildShips()` (around line 367):
```dart
                  // Ship Image
                  SizedBox(
                    height: isMe ? 100 : 80,
                    child: Image.network(
                      ship.url, // Changed from ship.imageUrl
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(Icons.directions_boat, size: isMe ? 80 : 60, color: Colors.brown);
                      },
                    ),
                  ),
```

#### 3. Modifications to `lib/screens/squad_details_screen.dart`
Update the properties from `imageUrl` -> `url` and `name` -> `tier` (since `name` is no longer parsed).
```dart
                      if (ship.url.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: ship.url, // Changed from ship.imageUrl
                          height: 140,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => const CircularProgressIndicator(),
                          errorWidget: (context, url, error) => const Icon(Icons.directions_boat, size: 100, color: Colors.white54),
                        )
                      else
                        const Icon(Icons.directions_boat, size: 100, color: Colors.white54),
                      const SizedBox(height: 20),
                      Text(
                        'Tier ${ship.tier}', // Changed from ship.name
                        style: const TextStyle(color: Colors.amber, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Hind Siliguri'),
                      ),
```

---

## Verification & Testing Method

1. **Static Analysis**: Run `flutter analyze` after applying the modifications to confirm that no compilation or lint errors exist.
2. **Unit Testing**: Run `flutter test` to ensure that existing widget/unit tests still pass.
3. **Execution Verification**:
   * Temporarily disable internet connectivity or set a breakpoint during the remote config fetch to ensure the parser correctly uses the new `_kDefaultSquadShips` fallback JSON.
   * Verify the UI of `SquadDetailsScreen` and `OceanRaceScreen` shows the ship images correctly.
