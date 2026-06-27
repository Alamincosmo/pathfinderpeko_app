# Handoff Report — Explorer 3

## 1. Observation
- **`lib/data/models/ship_model.dart`**:
  - Declares legacy fields on lines 2–6:
    ```dart
    final String id;
    final String name;
    final String rank; // e.g., 'D', 'C', 'B', 'A', 'S'
    final int requiredXp;
    final String imageUrl;
    ```
  - Maps fields from raw map on lines 16–24:
    ```dart
    factory ShipModel.fromMap(Map<String, dynamic> map) {
      return ShipModel(
        id: map['id'] ?? '',
        name: map['name'] ?? 'Unknown Ship',
        rank: map['rank'] ?? 'D',
        requiredXp: map['required_xp'] ?? 0,
        imageUrl: map['image_url'] ?? '',
      );
    }
    ```
- **`lib/services/remote_config_service.dart`**:
  - Legacy `_kDefaultSquadShips` fallback JSON defined on lines 8–26 is a raw JSON list/array structure.
  - Decodes and parses the fallback/remote config JSON on lines 243–257:
    ```dart
    final rawStr = _remoteConfig.getString("squad_ships");
    final rawList = jsonDecode(rawStr) as List<dynamic>;
    _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
    ```
  - Selects ship by XP on lines 84–97 using `ship.requiredXp`.
- **`lib/screens/ocean_race_screen.dart`**:
  - Retrieves current ship on line 308:
    ```dart
    final ship = remoteConfig.getShipForXP(squad.totalLifetimeXP);
    ```
  - Uses `ship.imageUrl` on line 367:
    ```dart
    ship.imageUrl,
    ```
- **`lib/screens/squad_details_screen.dart`**:
  - Retrieves current ship on line 37.
  - Renders image using `ship.imageUrl` (lines 67, 69), `ship.name` (line 79), and `ship.rank` (line 91).

---

## 2. Logic Chain
1. The new JSON structure `{ "ships": [ { "tier": 1, "rank": "D", "minXP": 0, "url": "..." } ] }` has a root object with a `"ships"` list key, unlike the old JSON which was a top-level list.
2. Therefore, `jsonDecode(rawStr) as List<dynamic>` on line 246 of `remote_config_service.dart` will fail with a type cast error. It must be decoded as `Map<String, dynamic>` and then `['ships']` extracted as a list.
3. The fields `id`, `name`, `required_xp`, and `image_url` are replaced by `tier`, `minXP`, and `url` in the new JSON.
4. If `ShipModel`'s fields are updated directly to match the new schema properties, `remote_config_service.dart`, `ocean_race_screen.dart`, and `squad_details_screen.dart` must be updated because they directly access `imageUrl`, `requiredXp`, and `name`.
5. Using adapter getters (`imageUrl => url`, `requiredXp => minXP`, `name => 'Tier $tier'`, `id => 'ship_$tier'`) in `ShipModel` allows parsing of the new schema while avoiding modifications to the UI screens and `getShipForXP`'s comparison logic.

---

## 3. Caveats
- No code was changed during this investigation. All changes proposed are dry-run designs.
- We assume that the remote Firebase Remote Config server will be updated with the matching JSON structure at the same time as this code release, or that we must ensure the parser handles both gracefully (the recommended parser defaults to the new structure but can be adapted if dual-support is required).

---

## 4. Conclusion
To support the new schema, update the JSON parsing logic in `RemoteConfigService._parseCatalog()` and fallback string `_kDefaultSquadShips`, and refactor `ShipModel`. We recommend the **Backward-Compatible Adapter Approach (Option 1)** as it avoids touching the UI files and limits changes only to `ship_model.dart` and `remote_config_service.dart`.

---

## 5. Verification Method
1. Apply the recommended modifications in a local workspace.
2. Run standard Flutter build to verify compilation:
   ```bash
   flutter build apk --dry-run
   ```
3. Run project tests to ensure no regressions:
   ```bash
   flutter test
   ```
4. Perform manual verification by running the app and inspecting `OceanRaceScreen` (Ocean Race tab) and `SquadDetailsScreen` to confirm ships load and render correctly under both fallback defaults and remote updates.
