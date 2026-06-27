# Project: Pathfinder Duolingo-Style Real-Time League and Leaderboard System

## Architecture
We are implementing a highly cost-optimized, real-time weekly league system using a single-document NoSQL Micro-League architecture. This minimizes reads and writes, lowering Firebase usage costs.

### Data Flow
1. **Matchmaking (Dynamic Assignment)**: When a squad is formed or migrates to a new week's league, the client queries for an active league document matching the squad's tier with `memberCount < 10` using `limit(1)`.
2. **Transaction Join**: If found, a Firestore Transaction adds the squad to the league document's `squads` map and increments the `memberCount` by 1. If not found, a new league document is created.
3. **Weekly XP Updates**: When a squad member completes a level, their XP reward is added directly to `users/{uid}`, `squads/{squadId}`, and `leagues/{leagueId}` (specifically `squads.{squadId}.weeklyXP`) via a single atomic `WriteBatch` using `FieldValue.increment()`.
4. **Client-side Sorting & Rank Calculation**: The Flutter app listens to the current league document via `onSnapshot`. It sorts the `squads` list descending by `weeklyXP` locally in memory to calculate the rank or zone (1 to 10) dynamically. No rank/zone is saved in the database.
5. **Dynamic Ship Upgrades**: A Firebase Cloud Function triggers on changes to `squads/{squadId}.totalLifetimeXP` (or client updates it). It compares the XP to the Remote Config ship configuration and updates the squad's `shipUrl` in `squads/{squadId}` and `leagues/{leagueId}` atomically.

## Milestones
| # | Name | Scope | Dependencies | Status |
|---|------|-------|-------------|--------|
| 1 | Architecture & Refactor (`m1_league_data_models`) | Refactor models, implement `LeagueModel` and client-side model updates. | None | PLANNED |
| 2 | Matchmaking System (`m2_matchmaking_assignment`) | Implement transaction-based matchmaking logic in `SquadService` and `SquadProvider`. | M1 | PLANNED |
| 3 | Client-Side Sorting & UI integration (`m3_client_ui_race`) | Bind `OceanRaceScreen` and `SquadProvider` to listen to `leagues` collection, and sort squads client-side. | M2 | PLANNED |
| 4 | Dynamic Ship Upgrades (`m4_dynamic_ship_upgrades`) | Implement Cloud Function or atomic client check to sync squad's ship URL dynamically based on Remote Config minXP. | M3 | PLANNED |
| 5 | Testing & Integration Verification (`m5_verification_testing`) | Write and execute a test script validating all ACs: single document structure, zero extra writes, 12-squad matchmaking, and dynamic ship url upgrade. | M4 | PLANNED |

## Interface Contracts
### Leagues Document Structure (`leagues/{leagueId}`)
```json
{
  "leagueId": "string",
  "tier": "string",
  "status": "active | completed",
  "memberCount": "number",
  "endDate": "timestamp",
  "squads": {
    "squadId1": {
      "name": "string",
      "weeklyXP": "number",
      "shipUrl": "string",
      "totalLifetimeXP": "number"
    }
  }
}
```

### Squad Service & Provider APIs
- `SquadService.findOrCreateLeagueForSquad(String tier)` -> Queries active leagues with memberCount < 10, limit 1. Performs transaction or creates new document.
- `SquadProvider.initialize(String uid, String squadId)` -> Listens to the `leagues/{leagueId}` document directly, computes ranks dynamically.
