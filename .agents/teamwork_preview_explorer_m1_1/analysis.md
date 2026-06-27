# Analysis Report: Parsing and Rendering the New Ship JSON Structure

## Summary
The goal is to update the Pathfinder application's ship representation to parse a new JSON structure served from Firebase Remote Config:
```json
{
  "ships": [
    { "tier": 1, "rank": "D", "minXP": 0, "url": "..." }
  ]
}
```
This requires modifying `ShipModel` to map the fields properly and `RemoteConfigService` to parse the new structure (which is an object wrapping a list, instead of a direct list). We present two options for the transition:
* **Option A (Recommended)**: Maintains backward-compatible getters/properties on `ShipModel` (like `id`, `name`, `requiredXp`, `imageUrl`). This prevents breaking changes on rendering screens (`ocean_race_screen.dart` and `squad_details_screen.dart`), making it a safer and simpler refactoring.
* **Option B**: A direct refactoring of `ShipModel` properties, requiring updates to both model parsing and rendering code on the screen widgets.

---

## 1. Codebase Current State & Observations
* **`lib/data/models/ship_model.dart`**: Currently maps fields `id`, `name`, `rank`, `requiredXp` (`required_xp` in JSON), and `imageUrl` (`image_url` in JSON).
* **`lib/services/remote_config_service.dart`**: Holds the default fallback string `_kDefaultSquadShips` (currently a raw JSON List of 15 ships) and parses it using `jsonDecode(rawStr) as List<dynamic>`. It also exposes `getShipForXP(int xp)` to resolve the active ship based on a squad's total lifetime XP.
* **`lib/screens/ocean_race_screen.dart`**: Calls `remoteConfig.getShipForXP(...)` and references `ship.imageUrl`.
* **`lib/screens/squad_details_screen.dart`**: Calls `rc.getShipForXP(...)` and references `ship.imageUrl`, `ship.name`, and `ship.rank`.

---

## 2. Option A: Backward-Compatible Model (Recommended)
This approach minimizes changes in the widget files by deriving the legacy fields from the new properties.

### A. Modifications in `lib/data/models/ship_model.dart`
Update the model to store the new properties and define the previous properties as getters:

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

  // Backward compatibility getters
  String get id => 'ship_$tier';
  int get requiredXp => minXP;
  String get imageUrl => url;

  // Deriving the Bengali ship name for details screens
  String get name {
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
      default: return 'Tier $tier Ship';
    }
  }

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

### B. Modifications in `lib/services/remote_config_service.dart`

#### Update Fallback JSON String (`_kDefaultSquadShips`)
Replace the list with the nested object structure containing the 15 default ships:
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

#### Update parsing in `_parseCatalog`
Modify the parsing of `"squad_ships"` to decode as a map and retrieve the nested list:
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

#### Update `getShipForXP(int xp)`
Adjust the fallback initialization to match the new constructor:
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

### C. Modifications in UI Screens
* **`lib/screens/ocean_race_screen.dart`**: **None required**. `ship.imageUrl` stays valid through the getter.
* **`lib/screens/squad_details_screen.dart`**: **None required**. `ship.imageUrl`, `ship.name`, and `ship.rank` stay valid.

---

## 3. Option B: Native Refactoring (Direct Migration)
If keeping legacy getters is undesired, all usages of `ShipModel` can be directly refactored.

### A. Modifications in `lib/data/models/ship_model.dart`
```dart
class ShipModel {
  final int tier;
  final String rank;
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

### B. Modifications in `lib/services/remote_config_service.dart`
* Update default JSON fallback string `_kDefaultSquadShips` (same as Option A).
* Update `_parseCatalog` JSON extraction (same as Option A).
* Update `getShipForXP` helper (same as Option A).

### C. Modifications in `lib/screens/ocean_race_screen.dart`
Change line 367 to use the new `url` property:
```dart
<<<<
                  SizedBox(
                    height: isMe ? 100 : 80, // Make own ship slightly bigger
                    child: Image.network(
                      ship.imageUrl,
                      errorBuilder: (context, error, stackTrace) {
====
                  SizedBox(
                    height: isMe ? 100 : 80, // Make own ship slightly bigger
                    child: Image.network(
                      ship.url,
                      errorBuilder: (context, error, stackTrace) {
>>>>
```

### D. Modifications in `lib/screens/squad_details_screen.dart`
Modify how `imageUrl` and `name` are accessed on the ship instance (lines 67-81):
```dart
<<<<
                      if (ship.imageUrl.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: ship.imageUrl,
                          height: 140,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => const CircularProgressIndicator(),
                          errorWidget: (context, url, error) => const Icon(Icons.directions_boat, size: 100, color: Colors.white54),
                        )
                      else
                        const Icon(Icons.directions_boat, size: 100, color: Colors.white54),
                      const SizedBox(height: 20),
                      Text(
                        ship.name,
                        style: const TextStyle(color: Colors.amber, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Hind Siliguri'),
                      ),
====
                      if (ship.url.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: ship.url,
                          height: 140,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => const CircularProgressIndicator(),
                          errorWidget: (context, url, error) => const Icon(Icons.directions_boat, size: 100, color: Colors.white54),
                        )
                      else
                        const Icon(Icons.directions_boat, size: 100, color: Colors.white54),
                      const SizedBox(height: 20),
                      Text(
                        'Tier ${ship.tier} Ship',
                        style: const TextStyle(color: Colors.amber, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Hind Siliguri'),
                      ),
>>>>
```

---

## 4. Verification and Testing Method
To verify these changes:
1. Initialize/apply the code changes in a test branch.
2. Build the project using:
   `flutter build apk` (or `flutter test` to ensure there are no compilation errors).
3. Verify that Remote Config loads defaults successfully when offline and retrieves updated JSON structures when online.
4. Open the **Ocean Race Screen** and **Squad Details Screen** to verify that ship assets load and bob as expected, and the correct ship matches the user's/squad's lifetime XP.
