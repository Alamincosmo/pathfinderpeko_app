# Handoff Report — Security and Backend Review

## 1. Observation
- **Test execution results**: Running `flutter test` returned:
  ```
  00:01 +8: All tests passed!
  ```
- **Files reviewed**:
  - `firestore.rules` (specifically user rules lines 6-18, squads rules lines 20-35, and leagues rules lines 50-56).
  - `functions/index.js` (specifically lines 19-111 for `onSquadUpdate` trigger).
  - `remote_config.json` (specifically lines 33-38 for `squad_ships`).
  - `firebase.json` (specifically lines 6-8 for functions source config).
- **Verbatim code snippets**:
  - In `functions/index.js` (lines 50-52):
    ```javascript
    const fs = require("fs");
    const path = require("path");
    const configPath = path.join(__dirname, "../remote_config.json");
    ```
  - In `functions/index.js` (lines 90-95):
    ```javascript
          transaction.update(leagueRef, {
            [`squads.${squadId}.shipUrl`]: correctShipUrl,
            [`squads.${squadId}.totalLifetimeXP`]: totalLifetimeXP,
            [`squads.${squadId}.weeklyXP`]: after.weeklyXP || 0,
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          });
    ```
  - In `firestore.rules` (lines 54-56):
    ```javascript
      allow update: if request.auth != null && 
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.squadId != null;
    ```
  - In `firebase.json` (lines 6-8):
    ```json
      "functions": {
        "source": "functions"
      }
    ```

## 2. Logic Chain
- **Step 1 (Remote Config Loading)**: In `firebase.json`, the Cloud Functions source is configured to package and deploy only the `functions` directory. Therefore, files in the parent directory (like `../remote_config.json`) will not be uploaded or present in the deployed environment. This means the check `fs.existsSync(configPath)` will always return `false` on the server, causing the function to silently fall back to the hardcoded `ships` array.
- **Step 2 (Mismatched Configuration)**: The hardcoded `ships` array in `functions/index.js` contains different thresholds and entries (e.g. minXP 2000, 6000, 12000, etc.) compared to `remote_config.json` (0, 4900, 15000, 62000, 199000). Consequently, ship URL calculation will mismatch between client (using Remote Config template) and server.
- **Step 3 (Weekly XP Concurrency Clobber)**: The Cloud Function `onSquadUpdate` updates `squads.${squadId}.weeklyXP` with an absolute value (`after.weeklyXP || 0`). Because the client increments this field atomically in `leagues` using `FieldValue.increment()`, asynchronous trigger execution of the function will read stale weeklyXP data from the squad document and overwrite the league document, clobbering concurrent increments made by other squad members.
- **Step 4 (Rules Block Transactions)**: In `firestore.rules`, updates to `leagues/{leagueId}` require the user to have a non-null `squadId` in their user document. In `joinSquad` and `matchmakeAndCreateSquad` transactions, the client updates the user's `squadId` and the league document in the same transaction. Since security rules evaluate based on the database state *before* the transaction's writes are applied, the check fails, causing the transaction to fail and preventing users from joining squads or matchmaking.
- **Step 5 (Permissive Leagues Update)**: Any authenticated user with a `squadId` can update any league document, including other squads' data. The rule does not restrict updates to the user's own squad entry.

## 3. Caveats
- We did not deploy functions or rules to a live Firebase project, since the environment has network limitations. All deployment and rule evaluation behaviors were verified using logical inference from database rules/Cloud Functions constraints.
- We did not write rules tests (e.g., using `@firebase/rules-unit-testing`) because it was out of scope for the review-only role.

## 4. Conclusion
The current implementation has critical and major bugs. A verdict of **REQUEST_CHANGES** is issued.
- Concurrency clobbering on `weeklyXP` in functions must be removed (only update `shipUrl`).
- The Remote Config loading in functions must use the Admin SDK or have the JSON file moved inside `functions/`.
- Firestore security rules for `leagues` updates must be redesigned to avoid blocking transactions and to restrict updates to the user's own squad key.

## 5. Verification Method
- **To verify unit tests**: Run `flutter test` in `g:\Desktop\pathfinderApp`.
- **To inspect findings**: Open and read the final review report at `g:\Desktop\pathfinderApp\.agents\teamwork_preview_reviewer_fixes_2\review.md`.
