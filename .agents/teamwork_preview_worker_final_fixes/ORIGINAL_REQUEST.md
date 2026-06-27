## 2026-06-24T02:33:45Z
You are the Final Code Fix Implementer (teamwork_preview_worker). Your working directory is g:\Desktop\pathfinderApp\.agents\teamwork_preview_worker_final_fixes\.
Please apply these final critical fixes to the codebase immediately:

MANDATORY INTEGRITY WARNING:
DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A Forensic Auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

Tasks:
1. `functions/index.js`:
   - Refactor `onSquadUpdate` trigger to ONLY write/update the `shipUrl` field inside the league document and squad document when the ship URL changes. Remove `weeklyXP` and `totalLifetimeXP` writes to the league document within `onSquadUpdate` to prevent clobbering concurrent client increments.
   - For Remote Config, implement the dual-fetch strategy: first try loading from the local `../remote_config.json` file (if it exists); if that fails, try loading dynamically using the Firebase Admin Remote Config SDK `admin.remoteConfig().getTemplate()`; if both fail, use a hardcoded fallback array of ships aligned with the values in `remote_config.json` (0, 4900, 15000, 62000, 199000).
2. `firestore.rules`:
   - Update `leagues/{leagueId}` update rule: allow write if authenticated and:
     (a) their database user doc `squadId` is not null/empty, and they only update their own squad's entry under `squads.{userSquadId}`:
         `request.resource.data.squads.diff(resource.data.squads).affectedKeys().hasOnly([get(/databases/$(database)/documents/users/$(request.auth.uid)).data.squadId])`
     (b) or their user doc `squadId` is null/empty (allowing matchmaking/join transactions).
   - Update `squads/{squadId}` update rule: add `request.resource.data.memberUids.size() <= 5` constraint to enforce maximum squad size.
3. `firestore.indexes.json`:
   - Add a composite index configuration for `leagues` collection query on: status (ASCENDING), isDevLeague (ASCENDING), tier (ASCENDING), memberCount (ASCENDING) to support matchmaking queries.
4. Run `flutter test` to ensure all tests pass.

Write your handoff.md reporting all implemented changes, files changed, and compilation status. Report back when finished.
