## 2026-06-24T02:20:21Z
You are the Code Fix Implementer (teamwork_preview_worker). Your working directory is g:\Desktop\pathfinderApp\.agents\teamwork_preview_worker_m1_fixes\.
Please implement the following fixes in the codebase to resolve all issues identified in the reviews:

MANDATORY INTEGRITY WARNING:
DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A Forensic Auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

Tasks:
1. `lib/screens/level_play_screen.dart`:
   - Add a boolean guard `_hasFinishedHandled` inside `_LevelPlayScreenState` to prevent `_navigateToSuccess` from being executed multiple times when isFinished is true. Set it to true when starting the navigation, and check it at the beginning of `_navigateToSuccess`.
2. `lib/services/squad_service.dart`:
   - In `matchmakeAndCreateSquad`, accept a String `tier` parameter. Ensure the candidate search filters leagues by `'tier' == tier` and `'memberCount' < 10`. When creating a new league document, save the `'tier': tier` and `'memberCount': 1` fields. When adding a squad to a league in transaction, update `'memberCount': FieldValue.increment(1)`.
   - Update `joinSquad` and other league migration transactions to securely modify in-memory lists (memberUids, memberNames, memberStages, memberProfiles) and write them back in their entirety to prevent array mismatching.
3. `lib/logic/squad_provider.dart`:
   - In `sortedSquads`, implement a secondary deterministic sorting key (such as sorting by `a.squadId.compareTo(b.squadId)`) when `weeklyXP` is equal to prevent unstable sorting animations.
4. `lib/screens/ocean_race_screen.dart`:
   - In the wave assets `FutureBuilder` inside `build()`, check `if (snapshot.hasError)`. If there is an error, return a fallback layout (such as a container with background color `const Color(0xFF4AC4E6)`) instead of spinning forever in a soft-lock.
5. `functions/index.js`:
   - In `onSquadUpdate`, dynamically read the ship configurations from the parent project directory's `remote_config.json` file if it exists, parsing the JSON value from `parameters.squad_ships.defaultValue.value` to extract the `ships` list. Fall back to a default ship list if reading the file fails.
6. `firestore.rules`:
   - Make the Firestore security rules tighter and more secure for leagues and squads, ensuring write validations where appropriate.

Verify that all unit and widget tests compile and pass via `flutter test`. Write a handoff.md reporting all implemented changes, files changed, and compilation status. Report back when finished.
