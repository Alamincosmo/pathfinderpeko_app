# Handoff Report — Model Architecture Exploration

## 1. Observation
We observed the following elements in the Pathfinder codebase:
* **Collection Redundancy & Computed Fields**: In `lib/data/models/squad_model.dart`, lines 132-198 and 204-238 define `SquadRaceEntry` and `LeagueSummaryModel` with computed zone properties:
  ```dart
  final int zone;
  final String colorBand;
  final int previousZone;
  final Timestamp? zoneChangedAt;
  ```
  These fields are stored in the `leagueSummaries/{leagueId}` collection.
* **Matchmaking Race Condition**: In `lib/services/squad_service.dart`, lines 132-137 count squads inside a candidate league using a query:
  ```dart
  final squadCount = await _squads
      .where('currentLeagueId', isEqualTo: doc.id)
      .where('status', isEqualTo: 'active')
      .count()
      .get();
  ```
  This is executed outside of a transaction, meaning multiple squads could concurrently find a league with 9 members, join it simultaneously, and exceed the hard limit of 10 squads.
* **Client-Side Sorting**: In `lib/screens/ocean_race_screen.dart`, lines 339-354 perform client-side sorting of the squads to render them:
  ```dart
  squadsToRender.sort((a, b) => b.weeklyXP.compareTo(a.weeklyXP));
  ...
  final int calculatedZone = index + 1;
  ```
* **Dynamic Ship Upgrades**: In `lib/services/remote_config_service.dart`, lines 94-107 define `getShipForXP(int xp)` using ship specifications loaded from Remote Config:
  ```dart
  ShipModel getShipForXP(int xp) { ... }
  ```
  In `lib/screens/level_play_screen.dart`, lines 164-182 show XP updates written to the `squads` and `leagueSummaries` collections concurrently.

## 2. Logic Chain
* **Model Consolidation**: Because `OceanRaceScreen` calculates the zone dynamically via `squadsToRender.sort` and `index + 1`, storing `zone`, `colorBand`, `previousZone`, and `zoneChangedAt` in Firestore is redundant. Removing them allows us to simplify the database model. Merging `leagues` (metadata) and `leagueSummaries` (squads) into a single `leagues` collection represented by `LeagueModel` containing a `squads: Map<String, LeagueSquadEntry>` map eliminates collection clutter.
* **Atomic Matchmaking**: By storing `squadIds` (and the `squads` map) inside the `leagues/{leagueId}` document, we can read this document inside a Firestore transaction. Checking `squadIds.length < 10` inside the transaction guarantees thread-safe, overflow-free matchmaking.
* **Memory-Efficient Sorting & Animation**: By moving the stream listener to `leagues/{leagueId}` and performing in-memory sorting, the client dynamically determines ranks. Comparing the new rank with a stored `_previousCalculatedZone` in `SquadProvider` allows us to trigger the zone transition animations without writing state to the database.
* **Real-time Ship Tier Changes**: When `LevelPlayScreen._navigateToSuccess()` increments `totalLifetimeXP` atomically in the `leagues` collection using dot-notation, the real-time stream updates the provider, which triggers `OceanRaceScreen` to rebuild. Passing the updated `totalLifetimeXP` to `RemoteConfigService.getShipForXP` dynamically resolves the new ship URL.

## 3. Caveats
* **Write Permission/Deployment**: This is a read-only investigation. No changes were written to the active code. The implementation must be executed by the implementer agent.
* **Contention Risk**: If many squads finish levels at the exact same second, writing to the same league document could trigger rate limiting. Level completions are sparse (~3-5 mins), which mitigates this, but it must be monitored at scale.
* **Firestore Security Rules**: The security rules (`firestore.rules`) must be updated to allow clients to update `leagues/{leagueId}` using nested dot-notation fields.

## 4. Conclusion
We have proposed a detailed design and implementation strategy that merges collections, secures matchmaking with transactions, performs client-side sorting to eliminate database writes, and leverages Remote Config to dynamically update ship tiers in real-time.

## 5. Verification Method
1. Inspect `lib/data/models/squad_model.dart` and confirm it corresponds to the paths referenced in Section 1.
2. Verify that the proposed changes in `analysis.md` correctly replace the methods in `lib/services/squad_service.dart`, `lib/logic/squad_provider.dart`, and `lib/screens/level_play_screen.dart`.
3. Check the Firestore emulator logs after applying the transaction code to verify that concurrent matchmaking requests to a league with 9 members result in only one success, while others are rolled back and retried.
