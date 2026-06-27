# Code Correctness & Adversarial Review Report

**Date**: 2026-06-23T20:19:40Z  
**Reviewed by**: Code Correctness Reviewer (teamwork_preview_reviewer)

---

# PART 1: Quality Review

## Review Summary

**Verdict**: REQUEST_CHANGES

## Findings

### [Critical] Finding 1: Lack of Guard in `_navigateToSuccess()` Poses Risk of Multiple Database Writes & Screen Overlays

- **What**: In `LevelPlayScreen`, the `_onControllerUpdate` listener calls `_navigateToSuccess()` when `_controller.isFinished` becomes true. There is no boolean flag or guard in `LevelPlayScreen` to ensure `_navigateToSuccess()` is only invoked once.
- **Where**: `lib/screens/level_play_screen.dart` (lines 94–100, 144–214)
- **Why**: Since `LevelPlayScreen` remains in the widget tree while the results screen is shown, any subsequent update to the `LevelPlayController` (for instance, due to heart sync via `syncHearts()` from `_onAuthUpdate`) will call `notifyListeners()`. This fires `_onControllerUpdate` again, triggering `_navigateToSuccess()` a second time. This causes duplicate Firestore write batches (giving users duplicate XP) and pushes multiple `LevelResultScreen` instances onto the navigation stack.
- **Suggestion**: Add a boolean state guard (e.g. `_hasFinished` or similar) in `_LevelPlayScreenState` that is set to `true` on first entry to `_navigateToSuccess()`, and returns immediately if already true:
  ```dart
  bool _hasFinishedHandled = false;
  
  Future<void> _navigateToSuccess() async {
    if (_hasFinishedHandled) return;
    setState(() {
      _hasFinishedHandled = true;
    });
    ...
  }
  ```

### [Major] Finding 2: Discrepancy Between `PROJECT.md` Contract and Matchmaking (Missing Tier & MemberCount)

- **What**: The matchmaking database writes and queries do not implement the `tier` and `memberCount` contract specified in `PROJECT.md`.
- **Where**: `lib/services/squad_service.dart` (lines 72–220, 249–384)
- **Why**: `PROJECT.md` specifies that leagues are partitioned by tier (`"tier": "string"` in leagues structure) and matched with `memberCount < 10`. However, the implementation does not write a `tier` field to new league documents, does not filter candidates by a squad's tier, and does not maintain or query a `memberCount` field (relying instead on reading `squadIds.length` client-side). This breaks the requirement for segmented/tiered weekly leagues and increases transaction retry counts by not filtering out full leagues via query.
- **Suggestion**: Add the `tier` and `memberCount` fields when creating/updating leagues, pass `tier` through matchmaking methods, and include `tier` and `memberCount` filters in queries:
  ```dart
  final candidates = await _db.collection('leagues')
      .where('status', isEqualTo: 'active')
      .where('tier', isEqualTo: tier)
      .where('memberCount', isLessThan: 10)
      .limit(5)
      .get();
  ```

### [Major] Finding 3: Potential Infinite Spinner UI Soft-lock on Asset Load Failures

- **What**: The wave assets loaded via `Future.wait` inside `initState` of `OceanRaceScreen` do not handle errors.
- **Where**: `lib/screens/ocean_race_screen.dart` (lines 173–210)
- **Why**: If a device is offline or the assets server returns an error, the future completes with an error. The `FutureBuilder` does not check for `snapshot.hasError`. Because `snapshot.hasData` remains false, the screen will display `CircularProgressIndicator()` indefinitely, soft-locking the UI.
- **Suggestion**: Add error handling inside the `FutureBuilder` to show a fallback layout, a solid blue canvas paint, or local assets instead of spinning forever.

### [Minor] Finding 4: Insecure Firestore Rules for Leagues and Summaries

- **What**: The firestore rules allow write access to `leagues` and `leagueSummaries` to any authenticated user.
- **Where**: `firestore.rules` (lines 24–36)
- **Why**: While this is fine for dev matchmaking, in production it would allow users to modify leaderboard points or other squad data directly via client SDKs.
- **Suggestion**: Restrict write access to Cloud Functions, or add schema validation rules using request data.

---

## Verified Claims

- **Parsing of `LeagueModel` and `LeagueSquadEntry`** → verified via unit tests (`test/widget_test.dart`) and manual inspection → **PASS** (Correct deserialization, safe casts using `as num` and default fallbacks).
- **Client-Side Sorting** → verified via unit tests and provider analysis → **PASS** (Descending order sorting logic functions correctly).
- **Flutter Test Suite execution** → verified by running `flutter test` → **PASS** (All 7 unit and widget tests passed with zero compilation warnings or errors).

## Coverage Gaps

- **Cloud Functions / Backend verification** — risk level: **medium** — recommendation: Ensure the corresponding cloud function triggers exist for weekly migrations and dynamic ship url upgrades, as only the client-side fallbacks were verified.

## Unverified Items

- **Real-time multiplayer race update synchrony** — not verified due to single-user local environment limitations.

---

# PART 2: Adversarial Review

## Challenge Summary

**Overall risk assessment**: MEDIUM

## Challenges

### [High] Challenge 1: Unstable Sorting Triggers Phantom Rank/Zone Change Animations

- **Assumption challenged**: Assumes that `squads` map entries sorted by `weeklyXP` will remain in stable order when XP values are equal.
- **Attack scenario**: Two squads have equal weekly XP (e.g., both 0 XP at the start of a league, or tied during the week). During consecutive snapshot updates, Dart's `List.sort()` (which is unstable) combined with Firestore's map key sequencing may result in alternating positions `[SquadA, SquadB]` and `[SquadB, SquadA]`. 
- **Blast radius**: The `SquadProvider` listener computes zone changes by comparing current rank index with `_previousCalculatedZone`. Flipping positions will trigger false "Zone improved!" and "Zone worsened!" animation triggers repeatedly on every document snapshot change.
- **Mitigation**: Add a deterministic secondary tie-breaker in `sortedSquads` sorting (such as sorting alphabetically by `squadId` or `totalLifetimeXP` when `weeklyXP` matches):
  ```dart
  list.sort((a, b) {
    final cmp = b.weeklyXP.compareTo(a.weeklyXP);
    if (cmp != 0) return cmp;
    return a.squadId.compareTo(b.squadId); // deterministic tie-breaker
  });
  ```

---

## Stress Test Results

- **Offline Level Completion** → client does atomic transaction commit → offline cache delays write until reconnected, but double-finishing can cause offline-unsynced updates → **FAIL** (risk of multiple XP writes if screen is not locked).
- **Simultaneous Matchmaking** → two squads attempt to join a league with 9 members → Firebase transaction ensures atomic read/write and rolls back the second squad, pushing them to a new league → **PASS**.

## Unchallenged Areas

- **Cloud assets security**: Storage bucket access restrictions were not stress-tested.
