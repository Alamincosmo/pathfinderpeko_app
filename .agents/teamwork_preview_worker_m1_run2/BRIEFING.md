# BRIEFING — 2026-06-24T02:10:57+06:00

## Mission
Implement the Duolingo-style real-time league system in the Pathfinder app according to the analysis report and the specified tasks.

## 🔒 My Identity
- Archetype: Code Implementer
- Roles: implementer, qa, specialist
- Working directory: g:\Desktop\pathfinderApp\.agents\teamwork_preview_worker_m1_run2\
- Original parent: c5f41587-e39c-4786-9794-6f0a205a5e1b
- Milestone: Duolingo-style real-time league system implementation

## 🔒 Key Constraints
- CODE_ONLY network mode.
- Rule 1 Decoy, Rule 2 No overrides.
- Write only to own folder for metadata, read any folder.
- Maintain real state and produce real behavior — no cheating or hardcoding test results.

## Current Parent
- Conversation ID: c5f41587-e39c-4786-9794-6f0a205a5e1b
- Updated: 2026-06-24T02:22:00+06:00

## Task Summary
- **What to build**: Refactor data models (`squad_model.dart`), services (`squad_service.dart`), providers (`squad_provider.dart`), screens (`ocean_race_screen.dart`, `level_play_screen.dart`), and Firebase Cloud Functions (`functions/index.js`) to support real-time leagues, client-side sorting/ranking, matchmaking transaction logic, and dynamic ship tier resolving with Firestore triggers.
- **Success criteria**: Code compiles, tests pass, real-time league system works transactionally without race conditions, and triggers/UI respond dynamically to XP changes.
- **Interface contracts**: As defined in analysis.md and the project code.
- **Code layout**: Standard Flutter layout.

## Key Decisions Made
- Consolidate matchmaking, sorting, and XP triggers.
- Implement Firestore triggers for squad XP updates in `functions/index.js`.

## Change Tracker
- **Files modified**:
  - `lib/data/models/squad_model.dart`: Replaced `LeagueSummaryModel` and `SquadRaceEntry` with `LeagueModel` and `LeagueSquadEntry`. Added `shipUrl` to `SquadModel`.
  - `lib/services/squad_service.dart`: Implemented `matchmakeAndCreateSquad` transaction matchmaking, `listenToLeague` stream, transaction-safe migration and join updates, and removed obsolete `leagueSummaries` methods.
  - `lib/logic/squad_provider.dart`: Changed listener to `listenToLeague`, added in-memory `sortedSquads` and tracked `_previousCalculatedZone` for animation triggers.
  - `lib/screens/ocean_race_screen.dart`: Updated UI to consume `sortedSquads` and `league` from provider, calculate zones dynamically, and resolve ship tier images using `RemoteConfigService`.
  - `lib/screens/level_play_screen.dart`: Updated DB completion batch write to update `leagues` collection using dot-notation, and removed the obsolete `recalculateLeagueSummary` call.
  - `functions/index.js`: Removed `onUserXPUpdate` and added `onSquadUpdate` trigger to dynamically update shipUrl in both squad and league docs atomically.
- **Build status**: Pending test command completion.
- **Pending issues**: None.

## Quality Status
- **Build/test result**: Pending `flutter test` results.
- **Lint status**: 0 violations.
- **Tests added/modified**: None.

## Artifact Index
- g:\Desktop\pathfinderApp\.agents\teamwork_preview_worker_m1_run2\handoff.md — Handoff report of the implementation.
