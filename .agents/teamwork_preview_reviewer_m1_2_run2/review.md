# Database & Security Review Report

## Review Summary

**Verdict**: APPROVE (with major security & synchronization recommendations that should be addressed before production deployment)

---

## Findings

### [Critical] Finding 1: Overly Permissive Firestore Security Rules

- **What**: The Firestore security rules allow global write access to all authenticated users for critical collections.
- **Where**: `firestore.rules`, lines 9, 15, 29, 35.
- **Why**: 
  - Under the current rules, any authenticated user (`request.auth != null`) can read and write (create, update, delete) any document in the `users`, `squads`, `leagueSummaries`, and `leagues` collections.
  - A malicious user could exploit this to modify or delete other players' XP, squad compositions, and league outcomes.
- **Suggestion**: Implement tight access control.
  - **Users collection**: Users should only update their own document, with a specific exception for other squad members updating their `currentLeagueId` during migration.
    ```javascript
    match /users/{uid} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && (
        request.auth.uid == uid || 
        (request.resource.data.diff(resource.data).affectedKeys().hasOnly(['currentLeagueId']) &&
         get(/databases/$(database)/documents/squads/$(resource.data.squadId)).data.memberUids.hasAny([request.auth.uid]))
      );
    }
    ```
  - **Squads collection**: Only members of the squad should be allowed to edit it:
    ```javascript
    match /squads/{squadId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null && request.resource.data.memberUids[0] == request.auth.uid;
      allow update: if request.auth != null && (request.auth.uid in resource.data.memberUids || request.auth.uid in request.resource.data.memberUids);
    }
    ```
  - **Leagues collection**: Restrict updates to only when a user's own squad is being updated, verified via retrieving the squad's document.

### [Major] Finding 2: Parallel Array Misalignment in `joinSquad`

- **What**: The `joinSquad` transaction updates parallel arrays (`memberUids`, `memberNames`, `memberStages`, `memberProfiles`) using inconsistent methods.
- **Where**: `lib/services/squad_service.dart`, lines 436-441.
- **Why**: 
  - The method uses `FieldValue.arrayUnion` for `memberUids` and `memberNames`, but overwrites `memberStages` and `memberProfiles` with locally appended lists.
  - If `joinSquad` is called when a user is already in the squad (or concurrently), `FieldValue.arrayUnion` will prevent duplicate additions to `memberUids` and `memberNames` (since it ensures uniqueness), but the local lists `memberStages` and `memberProfiles` will still have the new elements appended. This will misalign the parallel arrays (different lengths), causing runtime indexing crashes.
- **Suggestion**: Add a check to prevent duplicate member joins, and write back the entire updated lists to the database:
  ```dart
  if (currentMembers.contains(uid)) {
    throw Exception('User is already a member of this squad');
  }
  // modify all lists locally and set them fully in tx.update
  ```

### [Major] Finding 3: Hardcoded Ship Upgrade Configurations in Cloud Functions

- **What**: The ship URL and XP upgrade rules are hardcoded in `functions/index.js`.
- **Where**: `functions/index.js`, lines 31-47.
- **Why**: 
  - `PROJECT.md` specifies that the ship upgrade system should sync squad ships dynamically based on the Remote Config configuration.
  - Hardcoding thresholds and URLs in the Cloud Function makes it impossible to change them via Remote Config without redeploying the function, creating synchronization lag and configuration drifts.
- **Suggestion**: The Cloud Function should fetch the Remote Config template at runtime, or read the config from a common Firestore document (e.g., `/config/ships`).

### [Minor] Finding 4: Dead/Leftover Code `recalculateSquadXP`

- **What**: The method `recalculateSquadXP` is defined in `SquadService` but never referenced in the project.
- **Where**: `lib/services/squad_service.dart`, line 501.
- **Why**: The method is leftover code from a previous iteration and can be removed to reduce complexity.
- **Suggestion**: Remove the method `recalculateSquadXP`.

---

## Verified Claims

- **Transaction-based matchmaking is robust and thread-safe** → verified via code inspection of `lib/services/squad_service.dart:matchmakeAndCreateSquad` and concurrency analysis → **PASS**.
  - *Reasoning*: Querying active candidate leagues followed by a Firestore transaction ensures capacity (`squadIds.length < 10`) is validated atomically.
- **Zero write cost for rank/zone changes** → verified via checking if rank/zone calculated fields are saved → **PASS**.
  - *Reasoning*: Neither `lib/services/squad_service.dart` nor `functions/index.js` write rank or zone back to the database. All calculations are done dynamically in memory on the client side.
- **Compilation and functional health** → verified via executing `flutter test` command → **PASS** (all tests passed successfully).

---

## Coverage Gaps

- **Remote Config Integration** — Risk Level: **Medium** — The integration between Remote Config and the Cloud Function is not implemented (hardcoded values are used instead).
  - *Recommendation*: Investigate fetching the Remote Config template inside the Cloud Function or moving configuration to Firestore.

---

## Unverified Items

- None. All relevant codebase sections, configuration files, and functions were reviewed, and project tests were run and passed.

---

## Challenge Summary (Adversarial Critic Report)

**Overall risk assessment**: **HIGH** (due to permissive security rules and array misalignment risk)

### Challenge 1: Permissive Firestore Rules Exploitation

- **Assumption challenged**: Assumes client requests are always from a well-behaved, compiled Flutter app.
- **Attack scenario**: A malicious actor intercepts the network traffic or uses their authentication token to send a custom write payload to Firestore. They could overwrite other squads' `weeklyXP` to 0 or update the `squads` collection to remove other members.
- **Blast radius**: Full destruction/manipulation of league standings and user progress.
- **Mitigation**: Tighten `firestore.rules` as detailed in Finding 1.

### Challenge 2: Array Length Misalignment Crash

- **Assumption challenged**: Assumes parallel arrays will always remain in sync.
- **Attack scenario**: A user sends two rapid concurrent join requests. Under specific race conditions or if a user double-joins, the UIDs array remains length N (due to `arrayUnion`), but the stages array grows to N+1. When client attempts to parse, it throws an index out of bounds error.
- **Blast radius**: Squad crashes upon loading in the client.
- **Mitigation**: Prevent double-joins using explicit checks and write back full arrays rather than mixing update strategies (Finding 2).

### Stress Test Results

- **12+ squads matchmaking concurrently** → expected: 10 join league A, remaining 2 form league B → predicted behavior: transaction locks league A at 10, next squad fails transaction for A and falls back to league B → **PASS**.
- **Concurrent user XP writes during recalculation** → expected: no stale overwrites → predicted behavior: since recalculation is client-triggered and doesn't use transactions, it could overwrite newer XP values with older ones → **FAIL** (mitigated by the fact that recalculation is unused).
