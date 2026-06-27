# Security and Backend Review Report

## Review Summary

**Verdict**: REQUEST_CHANGES

This review assessed the security rules (`firestore.rules`) and the backend Cloud Functions (`functions/index.js`) implemented by Worker 2. While the codebase successfully compiles and all Dart tests pass (`flutter test`), several critical and major security, concurrency, and architecture issues were identified that must be resolved.

---

## Findings

### [Critical] Finding 1: Concurrency and Race Condition in `onSquadUpdate`

- **What**: The Cloud Function `onSquadUpdate` overwrites `weeklyXP` and `totalLifetimeXP` in the league document with static values.
- **Where**: `functions/index.js`, lines 90-95.
- **Why**: The client updates `weeklyXP` and `totalLifetimeXP` atomically using `FieldValue.increment()`. If multiple squad members complete levels concurrently, the Cloud Function (which is triggered asynchronously on squad updates) will read a stale or intermediate state from the squad document and overwrite the league document with a static value. This will wipe out concurrent client-side increments.
- **Suggestion**: The Cloud Function should only update the `shipUrl` field (and totalLifetimeXP if necessary, though it is already updated by the client) and avoid writing `weeklyXP` since the client manages it atomically. Better yet, the Cloud Function should only update `shipUrl` in the league:
  ```javascript
  transaction.update(leagueRef, {
    [`squads.${squadId}.shipUrl`]: correctShipUrl,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  ```

### [Critical] Finding 2: Security Rules: Broken Matchmaking/Join/Migration Transactions

- **What**: The update rule for `leagues/{leagueId}` requires `get(/databases/$(database)/documents/users/$(request.auth.uid)).data.squadId != null`.
- **Where**: `firestore.rules`, lines 54-56.
- **Why**: During matchmaking and join-squad transactions, the client updates the user's `squadId` in `users/{uid}` and the league document in the same transaction. Since security rules evaluate based on the database state *before* the transaction's writes are applied, the user's `squadId` is still null in the database. As a result, the transaction is rejected, preventing users from joining squads or matchmaking.
- **Suggestion**: Instead of checking the user's `squadId` field in the user document, the rule should check that the user is in the squad document's `memberUids` (or is currently joining it), allowing the write if they belong to the squad being updated.

### [Major] Finding 3: Dynamic Remote Config File Path is Broken in Production

- **What**: The Cloud Function attempts to read the Remote Config template from `../remote_config.json` via the filesystem.
- **Where**: `functions/index.js`, lines 50-61.
- **Why**: Firebase Cloud Functions are deployed from the `functions` directory (defined in `firebase.json`). Files outside `functions/` (such as `remote_config.json` in the root) are not packaged and will be missing in production. Therefore, `fs.existsSync(configPath)` will always be `false`, forcing a fallback to the hardcoded `ships` array.
- **Suggestion**: Query the Remote Config template dynamically using the Firebase Admin SDK (`admin.remoteConfig().getTemplate()`) or copy the file into the `functions` folder during the build process.

### [Major] Finding 4: Security Rules: Permissive Update Loophole in `leagues/{leagueId}`

- **What**: Any authenticated user with a `squadId` can update any league document, and any field in it.
- **Where**: `firestore.rules`, lines 54-56.
- **Why**: The rule only checks if the user has a `squadId` in their user document, but doesn't verify that they only update their own squad's data under `squads.{squadId}` map. A user in Squad A could modify or delete Squad B's data in the league.
- **Suggestion**: Restrict the update rule so that users can only modify the nested map matching their own squad ID.

### [Major] Finding 5: Mismatched Default Ship Config

- **What**: The hardcoded fallback `ships` array in the Cloud Function does not match the actual thresholds defined in `remote_config.json`.
- **Where**: `functions/index.js`, lines 31-47.
- **Why**: In `remote_config.json`, the thresholds are `0`, `4900`, `15000`, `62000`, `199000`. In the fallback list, the thresholds are `0`, `2`, `2000`, `6000`, `12000`, ... `560000`. If Remote Config fails to load on the server but succeeds on the client, the client and server will have different ship upgrade criteria, leading to incorrect ship URLs in the database.
- **Suggestion**: Align the hardcoded fallback array in `functions/index.js` with the values in `remote_config.json`.

### [Minor] Finding 6: Security Rules: Missing Squad Size Limit Enforcement

- **What**: The update rule for `squads/{squadId}` does not check that the squad size is under 5.
- **Where**: `firestore.rules`, lines 26-34.
- **Why**: Although the client-side code enforces `const maxMembers = 5;`, the security rules do not. A malicious user could bypass client-side checks and join a squad that is already full.
- **Suggestion**: Add `request.resource.data.memberUids.size() <= 5` to the squad update rule.

---

## Verified Claims

- **Dart tests pass** → verified via running `flutter test` → **PASS**

---

## Coverage Gaps

- **Remote Config network fetch failure handling** — risk level: **Medium** — recommendation: ensure the client-side fallback list matches the backend fallback list.
- **Rules emulator test coverage** — risk level: **High** — recommendation: write JS/TS unit tests using `@firebase/rules-unit-testing` to automatically test transaction rules and prevent regressions.

---

## Unverified Items

- **Actual deployment behavior** — reason not verified: unable to deploy to live Firebase services in local test environment.

---

# Adversarial Challenge Report

## Challenge Summary

**Overall risk assessment**: HIGH

Adversarial testing identified two critical vulnerabilities:
1. A **concurrency clobbering bug** where the Cloud Function overwrites atomic client increments.
2. A **security rules logic error** where the database rules block legitimate matchmaking and joining transactions because the rules evaluate before the transaction writes are committed.

---

## Challenges

### [Critical] Challenge 1: Concurrency Overwrite of Weekly XP

- **Assumption challenged**: The Cloud Function assumes it is safe to write the absolute values of `weeklyXP` and `totalLifetimeXP` from the squad document to the league document.
- **Attack scenario**: Two users in the same squad finish levels simultaneously. User 1's client updates the squad and league. This triggers the Cloud Function. While the Cloud Function runs, User 2's client also updates the squad and league. The Cloud Function for User 1 then completes, writing the old weeklyXP (which does not include User 2's score) to the league document, resetting and clobbering User 2's progress.
- **Blast radius**: Squads will randomly lose weekly XP and ranks, leading to user frustration and support overhead.
- **Mitigation**: Only update `shipUrl` in the Cloud Function; let the client manage weekly XP updates atomically.

### [High] Challenge 2: Broken Matchmaking and Joining due to Rules Evaluation Order

- **Assumption challenged**: The database rules assume that the user's `squadId` is already committed to the database before the league update is evaluated.
- **Attack scenario**: A user joins a squad or creates a squad. The client runs a transaction that updates `users/{uid}` and `leagues/{leagueId}`. The update to `leagues/{leagueId}` is rejected by Firestore because the user's `squadId` is still null in the database state prior to the transaction's commit.
- **Blast radius**: Users cannot successfully join squads or matchmake into leagues in a real Firestore environment.
- **Mitigation**: Adjust rules to allow updates to `leagues/{leagueId}` if the squad being modified is the one being joined/created, validating membership against the incoming squad data or checking the squad document directly.

---

## Stress Test Results

- **Run all Dart tests** → Expected: all tests pass. Actual: all tests passed. → **PASS**
- **Simultaneous Level Completion** → Expected: both XP updates are recorded. Predicted: Cloud Function overwrites and clobbers one of the updates. → **FAIL**
- **Matchmake/Join Squad Transaction with Rules Active** → Expected: transaction succeeds. Predicted: transaction is aborted due to security rule violation. → **FAIL**
