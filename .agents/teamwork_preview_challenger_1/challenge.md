# Challenge Report

## Challenge Summary

**Overall risk assessment**: MEDIUM

While the core matchmaking partitioning (12 squads -> 2 leagues of 10 and 2) and single-document schema design are correct and robust, a critical data synchronization bug was uncovered during emulator testing. Specifically, when a squad's ship upgrades, the Cloud Function `onSquadUpdate` successfully updates the `shipUrl` across both the squad and league documents, but it fails to update the duplicated `totalLifetimeXP` inside the league document's entry. This results in stale and out-of-sync leaderboard data on the client side.

## Challenges

### [Medium] Challenge 1: Data Desynchronization in League Document

- **Assumption challenged**: The Cloud Function `onSquadUpdate` keeps the squad document and the league document map entry fully synchronized.
- **Attack scenario**: A squad completes levels, causing their `totalLifetimeXP` to increase and cross a ship upgrade threshold (e.g., crossing 4,900 or 15,000 XP). The Cloud Function `onSquadUpdate` triggers. It updates the squad's `shipUrl` in both documents. However, it does not propagate the new `totalLifetimeXP` into the league document's `squads` map entry.
- **Blast radius**: The squad's `totalLifetimeXP` inside `leagues/{leagueId}` remains stuck at `0` (or whatever its value was when they joined the league). The client app, listening to the league document via `onSnapshot` to render the leaderboard, will show the squad with `0` (or old) total lifetime XP, leading to inconsistent UI states and broken progression tracking.
- **Mitigation**: Update `functions/index.js` to modify the transaction block inside `onSquadUpdate` so it updates all duplicated squad fields (e.g., `totalLifetimeXP` and `weeklyXP`) in the league document:
  ```javascript
  if (leagueDoc.exists) {
    transaction.update(leagueRef, {
      [`squads.${squadId}.shipUrl`]: correctShipUrl,
      [`squads.${squadId}.totalLifetimeXP`]: totalLifetimeXP,
      [`squads.${squadId}.weeklyXP`]: after.weeklyXP || 0,
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
  ```

---

## Stress Test Results

### 1. Single Document League Design Verification
- **Scenario**: Matchmake squads and inspect the `leagues/{leagueId}` collection.
- **Expected behavior**: All squads are contained in the `squads` map of the single league document. No subcollections (such as `/leagues/{leagueId}/squads/...`) exist.
- **Actual behavior**: Verified that `listCollections()` on the league document returns an empty array. All squad entries are stored as map fields.
- **Result**: PASS ✔

### 2. Matchmaking 12-Squad Partitioning Simulation
- **Scenario**: Simulate 12 squads joining the Bronze tier sequentially under transaction matchmaking rules.
- **Expected behavior**: The first 10 squads partition into League 1 (capacity met). The remaining 2 squads partition into a newly created League 2.
- **Actual behavior**: League 1 memberCount = 10; League 2 memberCount = 2.
- **Result**: PASS ✔

### 3. Dynamic Ship URL Upgrade in Squad Document
- **Scenario**: Update squad `totalLifetimeXP` from 0 to 5,000 (crosses 4,900 Tier 2 threshold) and then to 16,000 (crosses 15,000 Tier 3 threshold).
- **Expected behavior**: The squad's `shipUrl` is updated automatically in `squads/{squadId}`.
- **Actual behavior**: Squad `shipUrl` successfully updated to `ship_c_rank` (Tier 2) and `ship_b_rank` (Tier 3).
- **Result**: PASS ✔

### 4. Dynamic Ship URL Upgrade propagation in League Document
- **Scenario**: Update squad `totalLifetimeXP` to trigger the Cloud Function and inspect `leagues/{leagueId}`.
- **Expected behavior**: The squad's `shipUrl` inside the league document's entry is updated to match the squad's document.
- **Actual behavior**: League entry `shipUrl` successfully updated to `ship_c_rank` and `ship_b_rank`.
- **Result**: PASS ✔

### 5. Squad Lifetime XP Synchronization in League Document
- **Scenario**: Verify `totalLifetimeXP` in the league document squads entry after the Cloud Function completes.
- **Expected behavior**: The league document entry `totalLifetimeXP` is updated to match the new value (5,000 and 16,000).
- **Actual behavior**: The league document entry `totalLifetimeXP` remained `0`.
- **Result**: FAIL ❌ (Bug found)

---

## Unchallenged Areas

- **Client UI Race Conditions** — Client-side sorting and local rank calculation were not challenged since no Flutter/Dart client runtime was executing in this test suite.
- **Scheduled resets** — The scheduled `dailyHeartReset` function was not evaluated as cron schedulers were skipped by the emulator.
