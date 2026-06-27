# Challenge Report — Firebase Cost-Optimization and Function Verification

## Challenge Summary

**Overall risk assessment**: HIGH (due to critical runtime crash in Cloud Function and unnecessary database write operations under load)

---

## Challenges

### 🔴 Critical Challenge 1: Runtime Crash in `onSquadUpdate` Cloud Function

- **Assumption challenged**: Assumed that the Cloud Function `onSquadUpdate` runs successfully and updates the database atomically.
- **Attack scenario / Failure mode**: When a squad's `totalLifetimeXP` is updated, the `onSquadUpdate` Cloud Function triggers. In `functions/index.js` at line 94, the function attempts to write `updatedAt: admin.firestore.FieldValue.serverTimestamp()`. However, `admin.firestore.FieldValue` is undefined in the installed version of `firebase-admin` (v12.1.0). This causes a `TypeError: Cannot read properties of undefined (reading 'serverTimestamp')` which crashes the Function execution and halts the Firestore emulator.
- **Blast radius**: Squad ship URLs will not be upgraded, and squad updates in the weekly league document will fail or fail to sync, causing the leaderboard to diverge from actual progress. Under load, this crashes the server/emulator.
- **Mitigation**: Change the import in `functions/index.js` to destructure `FieldValue` from `"firebase-admin/firestore"`:
  ```javascript
  const { FieldValue } = require("firebase-admin/firestore");
  ```
  And replace `admin.firestore.FieldValue.serverTimestamp()` with `FieldValue.serverTimestamp()`.

---

### 🟡 Medium Challenge 2: Redundant Write Operations (Cost Leak)

- **Assumption challenged**: Assumed that the database updates are fully cost-optimized.
- **Attack scenario / Failure mode**: 
  1. The client performs weekly XP updates via a `WriteBatch` affecting three documents: `users/{uid}`, `squads/{squadId}`, and `leagues/{leagueId}` (3 writes).
  2. This client write updates `squads/{squadId}.totalLifetimeXP`, which triggers the `onSquadUpdate` Cloud Function.
  3. The Cloud Function unconditionally executes a transaction that writes to `squads/{squadId}` (updating `shipUrl`) and `leagues/{leagueId}` (updating `shipUrl`, `totalLifetimeXP`, `weeklyXP`, `updatedAt`).
  4. Because this write transaction runs on *every* lifetime XP change, it adds 2 extra write operations to every single XP update, even when the ship URL does not change (which is 99% of the time, as ship upgrades are rare milestones).
- **Blast radius**: For 1000 XP updates, instead of 3000 client writes, the database undergoes 3000 client writes + 2000 Cloud Function writes, resulting in 5000 write operations. This increases Cloud Firestore write costs by 66% under normal play.
- **Mitigation**: Add a check in `onSquadUpdate` to compare the newly resolved `correctShipUrl` against the existing `before.shipUrl`. If they are identical, return early and do not run the transaction:
  ```javascript
  if (before.totalLifetimeXP === after.totalLifetimeXP) return null;
  ...
  // Resolve correctShipUrl...
  if (before.shipUrl === correctShipUrl) {
    logger.info(`Ship URL unchanged for squad ${squadId}. Skipping redundant transaction.`);
    return null;
  }
  ```

---

## Stress Test Results

| Scenario | Expected Behavior | Actual/Predicted Behavior | Pass/Fail |
|---|---|---|---|
| **Scenario 1: Rank changes on leaderboard** | Ranks are calculated in-memory on the client; zero database writes are performed. | Verified in `squad_provider.dart` (`sortedSquads` getter). Sorting is done on-the-fly. Zero extra writes. | **PASS** |
| **Scenario 2: Weekly XP updates on League** | Updating the weekly XP of squads in a league results in exactly 1 write per update on the league document. | Verified. Direct writes to `leagues/{leagueId}` do not trigger `onSquadUpdate` or other functions, resulting in exactly 1 write per update (1000 writes for 1000 updates). | **PASS** |
| **Scenario 3: Lifetime XP updates on Squads** | Updating `totalLifetimeXP` triggers the Cloud Function and upgrades the ship URL. | **FAIL** (Cloud Function crashes on `admin.firestore.FieldValue.serverTimestamp()` TypeError, halting execution and causing emulator exit). | **FAIL** |

---

## Unchallenged Areas

- **`processReferralCode` Trigger**: Did not challenge the logic of friendship links, but noted that it also relies on `admin.firestore.FieldValue.serverTimestamp()` in `functions/index.js` at line 140 and will crash if triggered.
- **`dailyHeartReset` Schedule**: Ignored in local testing because the pubsub emulator was not running, but it has no database writes implemented yet.
