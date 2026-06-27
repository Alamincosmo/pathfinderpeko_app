# Handoff Report

## 1. Observation
- Tested code by executing `flutter test` in `g:\Desktop\pathfinderApp`. Output: `All tests passed!` (7 tests in total: widget, isometric painter, ship model, remote config parsing).
- Analysed `lib/screens/level_play_screen.dart`. Found that `_onControllerUpdate` (lines 94–100) calls `_navigateToSuccess()` when `_controller.isFinished` is true. `_navigateToSuccess` is asynchronous and does not contain any execution guard.
- Checked `lib/services/squad_service.dart`. In `matchmakeAndCreateSquad` (lines 72–77, 176–188) and `_migrateSquadToNewLeague` (lines 350–362), new league creations omit the `tier` and `memberCount` fields, and candidates are not filtered by a squad's tier.
- Checked `lib/screens/ocean_race_screen.dart` (lines 173–210). In the `FutureBuilder` loading wave assets, `snapshot.hasError` is not checked, meaning any load failure yields an infinite loading spinner.
- Checked `lib/logic/squad_provider.dart` (lines 32–37). `sortedSquads` does not have a secondary tie-breaker in sorting.

## 2. Logic Chain
- The lack of a guard on `_navigateToSuccess()` means that if the controller fires multiple notifications after a level is finished (e.g., due to heart updates or other stream updates), `_navigateToSuccess()` executes multiple times. Because `_navigateToSuccess` performs Firestore batch commits with `FieldValue.increment(coinsEarned)`, this results in duplicate XP updates.
- The omission of `tier` and `memberCount` from the database representation and matchmaking queries directly violates the design contracts outlined in `PROJECT.md`. It causes all squads to matchmake into a single pool regardless of their tier, and leads to unnecessary client-side queries of full leagues.
- Pushing the wave image loading to `Future.wait` inside `initState` of `OceanRaceScreen` without error handling in `FutureBuilder` means any network disruption or missing CDN asset will result in `snapshot.hasData` being false forever. The screen remains locked in a loading spinner state.
- Unstable sorting in `sortedSquads` means squads with equal weekly XP can flip positions during document snapshot updates, triggering spurious rank improvement/worsening logs.

## 3. Caveats
- Real-time Firestore synchrony behavior for multi-user lobbies was not tested due to single-user local development constraints.
- Analyzed and verified security rules locally in `firestore.rules` but did not execute actual deploy commands.

## 4. Conclusion
- The codebase compiles and passes the unit test suite cleanly. However, multiple critical/major correctness and stability bugs must be addressed before proceeding. The verdict is `REQUEST_CHANGES`.

## 5. Verification Method
- **Command to verify tests**: `flutter test`
- **Verify issue 1 (double XP write)**: Add a mock level completion flow with multiple notifications and verify if the XP is incremented multiple times in Firestore.
- **Verify issue 2 (matchmaking specs)**: Query `leagues` collection in emulator / firebase console and verify if the `tier` and `memberCount` fields are present.
- **Verify issue 3 (UI soft-lock)**: Simulate offline mode or change asset URLs in remote config to invalid links, open `OceanRaceScreen`, and verify if the page hangs indefinitely.
