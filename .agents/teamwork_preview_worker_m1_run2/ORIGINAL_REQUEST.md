## 2026-06-24T02:10:57Z
You are the Code Implementer (teamwork_preview_worker). Your working directory is g:\Desktop\pathfinderApp\.agents\teamwork_preview_worker_m1_run2\.
Please perform the implementation of the Duolingo-style real-time league system based on the analysis report at g:\Desktop\pathfinderApp\.agents\teamwork_preview_explorer_m1_1_run2\analysis.md.

MANDATORY INTEGRITY WARNING:
DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A Forensic Auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

Tasks:
1. Refactor `lib/data/models/squad_model.dart`:
   - Replace `LeagueSummaryModel` and `SquadRaceEntry` with `LeagueModel` and `LeagueSquadEntry`.
   - Add `shipUrl` to `SquadModel` (defaults to the first ship URL if not present).
2. Refactor `lib/services/squad_service.dart`:
   - Replace matchmaking with `matchmakeAndCreateSquad` using Firestore transactions on the merged `leagues` collection as described in the analysis report.
   - Implement `listenToLeague(String leagueId)` returning `Stream<LeagueModel?>`.
   - Remove obsolete leagueSummaries functions.
3. Refactor `lib/logic/squad_provider.dart`:
   - Listen to `listenToLeague` instead of `listenToLeagueSummary`.
   - Implement in-memory sorting of squads to expose `sortedSquads`.
   - Track `_previousCalculatedZone` to trigger animations if zone changes.
4. Refactor `lib/screens/ocean_race_screen.dart`:
   - Consume `squadProvider.sortedSquads` and `squadProvider.league`.
   - Calculate zone dynamically: `calculatedZone = index + 1`.
   - Get the dynamic ship tier URL using `RemoteConfigService.getShipForXP(squadData.totalLifetimeXP)`.
5. Refactor `lib/screens/level_play_screen.dart`:
   - Update the database batch commit on level completion to increment `weeklyXP` and `totalLifetimeXP` inside the `leagues/{leagueId}` document using dot-notation: `'squads.${userModel.squadId}.weeklyXP': FieldValue.increment(coinsEarned)` and `'squads.${userModel.squadId}.totalLifetimeXP': FieldValue.increment(coinsEarned)`.
   - Remove the background call to `recalculateLeagueSummary`.
6. Refactor `functions/index.js`:
   - Remove the obsolete `onUserXPUpdate` trigger to prevent extra database writes.
   - Add a Firestore trigger on `squads/{squadId}` update: when `totalLifetimeXP` changes, resolve the correct ship URL based on the ship XP rules and update both the squad document (`shipUrl`) and the league document (`squads.{squadId}.shipUrl`) atomically.

Write your handoff.md reporting all implemented changes, files changed, and compilation status. Report back when finished.
