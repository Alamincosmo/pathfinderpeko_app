# Handoff Report: Explorer 2 (M1 Ship Model & Remote Config)

## 1. Observation
We observed the following definitions and usage patterns across the codebase:

* **ShipModel Definition** in `lib/data/models/ship_model.dart` (lines 1–25):
  ```dart
  class ShipModel {
    final String id;
    final String name;
    final String rank; // e.g., 'D', 'C', 'B', 'A', 'S'
    final int requiredXp;
    final String imageUrl;
    ...
    factory ShipModel.fromMap(Map<String, dynamic> map) {
      return ShipModel(
        id: map['id'] ?? '',
        name: map['name'] ?? 'Unknown Ship',
        rank: map['rank'] ?? 'D',
        requiredXp: map['required_xp'] ?? 0,
        imageUrl: map['image_url'] ?? '',
      );
    }
  }
  ```

* **RemoteConfigService Ship Fallback** in `lib/services/remote_config_service.dart` (lines 8–25):
  ```dart
  const _kDefaultSquadShips = '''
  [
    { "id": "ship_1", "name": "ভাঙা ডিঙ্গি", "rank": "D", "required_xp": 0, "image_url": "https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155148/ship_d_rank_1782155148726.png" },
    ...
  ]
  ''';
  ```

* **RemoteConfigService Parsing and Sort** in `lib/services/remote_config_service.dart` (lines 243–257):
  ```dart
      // Parse squad_ships
      try {
        final rawStr = _remoteConfig.getString("squad_ships");
        final rawList = jsonDecode(rawStr) as List<dynamic>;
        _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
        // Sort by required XP to be safe
        _squadShips.sort((a, b) => a.requiredXp.compareTo(b.requiredXp));
      } catch (e) {
        if (kDebugMode) print("squad_ships parse error: $e");
        try {
          final rawList = jsonDecode(_kDefaultSquadShips) as List<dynamic>;
          _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
          _squadShips.sort((a, b) => a.requiredXp.compareTo(b.requiredXp));
        } catch (_) {}
      }
  ```

* **RemoteConfigService Lookup** in `lib/services/remote_config_service.dart` (lines 84–97):
  ```dart
    ShipModel getShipForXP(int xp) {
      if (_squadShips.isEmpty) {
        return ShipModel(id: 'default', name: 'Unknown', rank: 'D', requiredXp: 0, imageUrl: '');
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
  ```

* **Ocean Race UI Usage** in `lib/screens/ocean_race_screen.dart` (lines 308 & 367):
  ```dart
  final ship = remoteConfig.getShipForXP(squad.totalLifetimeXP);
  ...
  ship.imageUrl,
  ```

* **Squad Details UI Usage** in `lib/screens/squad_details_screen.dart` (lines 37, 67, 69, 79, 91):
  ```dart
  final ship = rc.getShipForXP(totalXP);
  ...
  if (ship.imageUrl.isNotEmpty) CachedNetworkImage(imageUrl: ship.imageUrl, ...)
  ...
  ship.name
  ...
  Rank: ${ship.rank}
  ```

---

## 2. Logic Chain
1. **Target JSON Structure**: The new structure has a top-level key `"ships"` mapping to a list of ship objects containing `tier` (int), `rank` (string), `minXP` (int), and `url` (string).
2. **Parsing Strategy**:
   * The `_parseCatalog()` parser currently assumes `rawStr` represents a list. Under the new structure, it represents a map, so we must access `rawMap['ships']` first.
   * `ShipModel.fromMap` must parse the fields `tier`, `rank`, `minXP`, and `url`.
3. **API & UI Compatibility**:
   * Changing the field names `imageUrl` and `requiredXp` to `url` and `minXP` would cause compile errors in `ocean_race_screen.dart` and `squad_details_screen.dart`.
   * The fields `id` and `name` are entirely absent from the new JSON. `squad_details_screen.dart` depends on `ship.name` to render the ship's friendly name.
4. **Resolution**:
   * By retaining the old property names (`id`, `name`, `requiredXp`, `imageUrl`) as Dart **getters** in `ShipModel`, we keep full backward compatibility.
   * We map `tier` to the original Bengali names in a static helper inside `ShipModel` to ensure the name tag on the UI does not show generic strings.
   * Update the sorting logic and `getShipForXP` to use `minXP` (or keep the `requiredXp` getter) without making changes to UI controllers.

---

## 3. Caveats
* **Assumed Name Mapping**: It is assumed that we want to keep the original Bengali names ("ভাঙা ডিঙ্গি", "পুরনো কাঠের নৌকা", etc.) for the 15 tiers. If the names are expected to be changed or fetched dynamically, a separate remote config key or schema change would be required.

---

## 4. Conclusion
We recommend modifying:
1. `ShipModel` to parse `tier`, `rank`, `minXP`, and `url`, and expose getters for `id`, `name`, `requiredXp`, and `imageUrl`.
2. `RemoteConfigService` to parse `squad_ships` as a JSON map rather than a list, updated `getShipForXP` default return, and updated `_kDefaultSquadShips` fallback JSON.
3. Keep `ocean_race_screen.dart` intact.

The exact modifications are detailed in the `analysis.md` report.

---

## 5. Verification Method
* **Compilation Analysis**: Run `flutter analyze` to ensure there are no static type or compile errors.
* **Test Command**: Run `flutter test` to ensure existing widget tests pass.
* **Manual Verification**: Run the app locally and navigate to the Ocean Race screen to verify ships render correctly with images, and go to the Squad Details screen to confirm name and rank rendering.
