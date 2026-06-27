# Handoff Report

## 1. Observation
- **Test Executed**: We wrote and ran a Node.js test script `restart_emulators.js` inside `g:\Desktop\pathfinderApp\.agents\teamwork_preview_challenger_1\`.
- **Command Output**:
  ```
  Testing Dynamic Ship URL Upgrade via Cloud Function...
  Target squad: 3JP6YEgT3vJTr23ZvlB5 in league: hESeGzxoMmHCWQx2SjIt
  Initial ship URL: https://res.cloudinary.com/dpv4ufsra/image/upload/v1782190118/Bengali_wooden_rowboat_game_asset_202606230222-removebg-preview_x728z4.webp
  Updating totalLifetimeXP to 5000 (threshold for Tier 2/C is 4900)...
  Waiting for Cloud Function trigger (25 seconds)...
  ...
  [Emulator] i  functions: Beginning execution of "us-central1-onSquadUpdate"
  [Emulator] >  {"severity":"INFO","message":"Atomically updated shipUrl to https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155167/ship_c_rank_1782155167320.png for squad 3JP6YEgT3vJTr23ZvlB5 and league hESeGzxoMmHCWQx2SjIt"}
  [Emulator] i  functions: Finished "us-central1-onSquadUpdate" in 1287.0707ms
  ...
  Updated squad shipUrl: https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155167/ship_c_rank_1782155167320.png
  Updated squad totalLifetimeXP: 5000
  League entry shipUrl: https://res.cloudinary.com/dpv4ufsra/image/upload/v1782155167/ship_c_rank_1782155167320.png
  League entry totalLifetimeXP: 0
  ...
  ❌ Squad totalLifetimeXP is NOT synchronized in league document! (Bug Detected)
  ```
- **Code Inspected**: In `functions/index.js` lines 111-118:
  ```javascript
  if (leagueDoc.exists) {
    transaction.update(leagueRef, {
      [`squads.${squadId}.shipUrl`]: correctShipUrl,
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
  ```

## 2. Logic Chain
1. We simulated matchmaking 12 squads and upgrading the 12th squad (`totalLifetimeXP` = 5000).
2. The Cloud Function `onSquadUpdate` triggered and successfully ran a transaction to update both documents (squad and league).
3. The squad document updated correctly (both `shipUrl` and `totalLifetimeXP` are set to `5000` and `ship_c_rank` respectively).
4. The league document squads entry map was updated with `shipUrl: ship_c_rank`, but its `totalLifetimeXP` remained `0`.
5. Inspected `functions/index.js` and observed that inside the transaction update block (lines 111-116), the update mapping only specifies `[`squads.${squadId}.shipUrl`]: correctShipUrl` and `updatedAt`. It completely omits updating `totalLifetimeXP` or `weeklyXP` within the `squads` map entry.
6. Therefore, the squad's `totalLifetimeXP` inside the league document is never updated during ship upgrades, leading to out-of-sync data.

## 3. Caveats
- No caveats. The bug is 100% reproducible inside the local Firestore Emulator environment.

## 4. Conclusion
The single-document league design and matchmaking partitioning logic are correct and work exactly as intended. However, a data synchronization bug exists in `functions/index.js` inside the `onSquadUpdate` Cloud Function where `totalLifetimeXP` is not updated inside the league document when a squad's ship upgrades.

## 5. Verification Method
1. Run the test script:
   ```bash
   node g:\Desktop\pathfinderApp\.agents\teamwork_preview_challenger_1\restart_emulators.js
   ```
2. The script will automatically boot the emulators, wait for initialization, and run all 3 test suites, printing a detailed test execution summary indicating the failure in `Squad Lifetime XP Sync in League`.
