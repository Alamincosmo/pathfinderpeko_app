# Ship Configuration Parsing and Rendering Analysis

## Executive Summary
This report analyzes the migration of the ship configuration data structure retrieved via Firebase Remote Config to a new JSON format:
```json
{
  "ships": [
    { "tier": 1, "rank": "D", "minXP": 0, "url": "..." }
  ]
}
```
Currently, the system uses a flat JSON array of objects representing ships, each with `id`, `name`, `rank`, `required_xp`, and `image_url` fields.

We present two approaches for this migration:
1. **Option 1: The Backward-Compatible Adapter Approach (Recommended)**: Update `ShipModel` to parse the new structure but expose getters matching the old properties. This minimizes changes to other files and protects the app from UI rendering regressions.
2. **Option 2: The Direct Refactoring Approach**: Fully rename model fields and refactor all references in `RemoteConfigService` and the UI screens (`ocean_race_screen.dart` and `squad_details_screen.dart`).

---

## 1. Schema Comparison

| Old Field / Format | New Field / Format | Notes |
|---|---|---|
| Root is `List<dynamic>` | Root is `Map<String, dynamic>` with `"ships"` key | Requires decoding as Map first |
| `id` (String) | `tier` (int) | Can be mapped as `'ship_$tier'` |
| `name` (String) | (Missing) | Can be generated dynamically as `'Tier $tier'` |
| `rank` (String) | `rank` (String) | No change in format |
| `required_xp` (int) | `minXP` (int) | Renamed |
| `image_url` (String) | `url` (String) | Renamed |

---

## 2. Option 1: Backward-Compatible Adapter Approach (Recommended)

In this approach, we update `ShipModel` to store the new fields (`tier`, `rank`, `minXP`, `url`) and add backward-compatible getters for the legacy properties. This ensures that the UI screens and other consumers of `ShipModel` compile and function without any modifications.

### A. Modifications to `lib/data/models/ship_model.dart`
Replace the entire content of `lib/data/models/ship_model.dart` with:

```dart
class ShipModel {
  final int tier;
  final String rank; // e.g., 'D', 'C', 'B', 'A', 'S'
  final int minXP;
  final String url;

  // Backward-compatible getters
  String get id => 'ship_$tier';
  String get name => 'Tier $tier';
  int get requiredXp => minXP;
  String get imageUrl => url;

  ShipModel({
    required this.tier,
    required this.rank,
    required this.minXP,
    required this.url,
  });

  factory ShipModel.fromMap(Map<String, dynamic> map) {
    return ShipModel(
      tier: map['tier'] ?? 1,
      rank: map['rank'] ?? 'D',
      minXP: map['minXP'] ?? 0,
      url: map['url'] ?? '',
    );
  }
}
```

### B. Modifications to `lib/services/remote_config_service.dart`

#### 1. Default Fallback String Update (`_kDefaultSquadShips`)
Replace the legacy JSON array on lines 8–26 with the new schema object:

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

#### 2. Parsing logic in `_parseCatalog()`
Update parsing block (lines 243–257) to retrieve the Map root, parse the `ships` key, and sort by `requiredXp`:

```dart
    // Parse squad_ships
    try {
      final rawStr = _remoteConfig.getString("squad_ships");
      final rawMap = jsonDecode(rawStr) as Map<String, dynamic>;
      final rawList = rawMap['ships'] as List<dynamic>;
      _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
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
```

### C. Impact on `getShipForXP` and UI Screens
- **`getShipForXP` in `RemoteConfigService`**: **No changes** are required. It will continue to use `ship.requiredXp` via the getter.
- **`lib/screens/ocean_race_screen.dart`**: **No changes** are required. The ship image rendering relies on `ship.imageUrl`, which works via the getter.
- **`lib/screens/squad_details_screen.dart`**: **No changes** are required. Uses of `ship.imageUrl`, `ship.name`, and `ship.rank` continue to work via the getters.

---

## 3. Option 2: Direct Refactoring Approach

This approach completely replaces legacy properties in `ShipModel` with the new properties. This requires updating all usages of the old properties across the application.

### A. Modifications to `lib/data/models/ship_model.dart`
Update the model definition:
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

  factory ShipModel.fromMap(Map<String, dynamic> map) {
    return ShipModel(
      tier: map['tier'] ?? 1,
      rank: map['rank'] ?? 'D',
      minXP: map['minXP'] ?? 0,
      url: map['url'] ?? '',
    );
  }
}
```

### B. Modifications to `lib/services/remote_config_service.dart`

#### 1. Default Fallback String Update (`_kDefaultSquadShips`)
Same as Option 1 (see above).

#### 2. Parsing logic in `_parseCatalog()`
Update parsing to decode the Map root, parse the `ships` key, and sort by `minXP`:

```dart
    // Parse squad_ships
    try {
      final rawStr = _remoteConfig.getString("squad_ships");
      final rawMap = jsonDecode(rawStr) as Map<String, dynamic>;
      final rawList = rawMap['ships'] as List<dynamic>;
      _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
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

#### 3. Method `getShipForXP(int xp)`
Update helper implementation to use `ship.minXP`:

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

### C. Modifications to `lib/screens/ocean_race_screen.dart`
Update ship image url lookup (line 367):
```dart
                  // Ship Image
                  SizedBox(
                    height: isMe ? 100 : 80, // Make own ship slightly bigger
                    child: Image.network(
                      ship.url, // Changed from ship.imageUrl
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(Icons.directions_boat, size: isMe ? 80 : 60, color: Colors.brown);
                      },
                    ),
                  ),
```

### D. Modifications to `lib/screens/squad_details_screen.dart`
Update references to the ship properties in the details card widget:
```dart
                      if (ship.url.isNotEmpty) // Changed from ship.imageUrl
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

## Conclusion & Recommendation
We recommend **Option 1 (Backward-Compatible Adapter)**. Since this model is consumed in rendering lists (where a typo or broken reference causes runtime crashes), keeping the getters avoids breaking UI files and simplifies changes down to just the model and the remote config service.
