# Handoff Report - Explorer 1

## 1. Observation
During the read-only investigation, the following file segments and properties were identified:

* **`lib/data/models/ship_model.dart`**:
  Defines properties:
  ```dart
  final String id;
  final String name;
  final String rank; 
  final int requiredXp;
  final String imageUrl;
  ```
  And parsing factory:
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

* **`lib/services/remote_config_service.dart`**:
  Fallback `_kDefaultSquadShips` is defined as a JSON list string:
  ```dart
  const _kDefaultSquadShips = '''
  [
    { "id": "ship_1", "name": "ভাঙা ডিঙ্গি", "rank": "D", "required_xp": 0, "image_url": "..." },
    ...
  ]
  ''';
  ```
  Parsed as list:
  ```dart
  final rawList = jsonDecode(rawStr) as List<dynamic>;
  _squadShips = rawList.map((e) => ShipModel.fromMap(e as Map<String, dynamic>)).toList();
  ```

* **`lib/screens/ocean_race_screen.dart`**:
  Obtains the ship model and uses the property `imageUrl`:
  ```dart
  final ship = remoteConfig.getShipForXP(squad.totalLifetimeXP);
  ...
  ship.imageUrl
  ```

* **`lib/screens/squad_details_screen.dart`**:
  Obtains the ship model and uses properties `imageUrl`, `name`, and `rank`:
  ```dart
  final ship = rc.getShipForXP(totalXP);
  ...
  ship.imageUrl
  ship.name
  ship.rank
  ```

---

## 2. Logic Chain
1. The new JSON structure `{ "ships": [ { "tier": 1, "rank": "D", "minXP": 0, "url": "..." } ] }` has different property names (`tier`, `minXP`, `url`) compared to the current ones (`id`, `required_xp`, `image_url`).
2. The outer structure of the new JSON is a JSON Map/Object wrapping a list under the `"ships"` key, whereas the current fallback and Remote Config value are direct JSON Lists.
3. Therefore, `RemoteConfigService` parsing needs to decode the string as a `Map<String, dynamic>` and then extract `['ships']` as a `List<dynamic>`.
4. To avoid modifying downstream rendering code in `ocean_race_screen.dart` and `squad_details_screen.dart`, we can define `id`, `name`, `requiredXp`, and `imageUrl` as backward-compatible getters in `ShipModel` (Option A).
5. If we don't keep them as getters (Option B), we must also edit `ocean_race_screen.dart` and `squad_details_screen.dart` to use `ship.url` and generate ship names dynamically (e.g. `'Tier ${ship.tier}'`).

---

## 3. Caveats
* Checked references using `Select-String` search in PowerShell. Dynamic uses of the model or properties without type declarations might not have been caught.
* Assumed the original Bengali names for the 15 tiers are worth preserving via hardcoded mapping getters, which was detailed in Option A.

---

## 4. Conclusion
We recommend implementing Option A (Backward-Compatible Model) by:
1. Redefining `ShipModel` with properties `tier`, `rank`, `minXP`, and `url`, and keeping the old properties as backward-compatible getters.
2. Modifying `RemoteConfigService`'s `_kDefaultSquadShips` string, parsing logic in `_parseCatalog()`, and the fallback instantiation in `getShipForXP(int xp)`.
3. Making zero changes to `ocean_race_screen.dart` and `squad_details_screen.dart`.

---

## 5. Verification Method
To verify:
1. Apply the recommended modifications to `lib/data/models/ship_model.dart` and `lib/services/remote_config_service.dart`.
2. Run standard flutter tests or compile commands:
   * `flutter test`
   * `flutter build apk` (or `flutter build ios` / build targets)
3. Ensure no compiler or analyzer errors are triggered in any of the four files.
4. Launch the app and check the Ocean Race Screen and Squad Details Screen UI to confirm that ships render and match the XP properly.
