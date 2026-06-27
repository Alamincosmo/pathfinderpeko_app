# QA & Risk Research Report: Pathfinder Caching & Sync Architecture

This report details security, concurrency, synchronization, memory, and performance risks identified in the Pathfinder (পাথফাইন্ডার) Flutter app's hybrid Firestore + Hive architecture. It evaluates the impact of these risks on budget devices (2-4GB RAM) used by Bangladeshi SSC students.

---

## 1. Observation

### A. Hive Caching & Serialization Mismatch (Critical Data Loss Bug)
In `lib/data/models/user_model.dart` (lines 307–366), the Hive `UserModelAdapter` class only read/writes a subset of fields (13 out of 29):
```dart
312:   UserModel read(BinaryReader reader) {
313:     final numOfFields = reader.readByte();
...
318:     return UserModel(
319:       uid: fields[0] as String? ?? '',
320:       name: fields[1] as String? ?? '',
321:       email: fields[2] as String? ?? '',
322:       balance: fields[3] as int? ?? 0,
323:       totalXP: fields[4] as int? ?? 0,
324:       weeklyXP: fields[5] as int? ?? 0,
325:       leagueTier: fields[6] as String?,
326:       subjects: (fields[7] as List?)?.cast<String>() ?? [],
327:       classLevel: fields[8] as String? ?? '',
328:       hearts: fields[9] as int? ?? 5,
329:       profile: fields[10] as String? ?? '',
330:       squadId: fields[11] as String?,
331:       currentLeagueId: fields[12] as String?,
332:     );
333:   }
```
**Omitted Fields**: `dob`, `gender`, `phone`, `characters`, `currentCharacter`, `videoURL`, `createdAt`, `cityBuildings` (layout), `subjectLevels` (learning progress), `characterStage` (evolution stage), `subjectBadges`, `inviteCode`, `invitedFriendUids`, `pendingSquadInviteUid`, `sessionCount7Days`, `heartsResetAt`.

### B. Offline Reconnection Cache Overwrite (Sync Bug)
In `lib/logic/auth/auth_provider.dart` (lines 60–120), the listener `_setupUserListener(String uid)` automatically writes any incoming Firestore document updates directly to the local Hive cache, overriding the local instance without checking if there are pending offline local mutations:
```dart
62:     _userSubscription = _firestoreService.listenToUser(uid).listen((userModel) {
...
109:           if (changed) {
110:             hiveService.saveUser(_currentUser!);
111:             notifyListeners();
112:           }
```
Furthermore, the `onHeartLost` and other gameplay updates write directly to Firestore (lines 110–112 in `level_play_controller.dart`), which queues writes in Firestore's internal offline cache but does not synchronize with Hive:
```dart
111:     onHeartLost?.call();
```

### C. Direct Client-Side Writes & Security Rule Violations (Security Risk)
In `lib/services/squad_service.dart` (lines 80–107, 370–476), complex coordination operations such as `createSquad()`, `joinSquad()`, `recalculateSquadXP()`, and `recalculateLeagueSummary()` (re-ranking squads with a 5% push-out buffer) are performed directly from the client.
For example, `recalculateLeagueSummary` performs a direct write to `leagueSummaries/{leagueId}`:
```dart
471:       await _leagueSummaries.doc(leagueId).set({
472:         'leagueId': leagueId,
473:         'updatedAt': now,
474:         'squads': updatedSquads,
475:       });
```

### D. Race Conditions in Auth and Async Gaps (Concurrency Bugs)
1. **Asynchronous writing inside synchronous stream listener**:
   In `lib/logic/auth/auth_provider.dart` (lines 64–71), `generateUniqueInviteCode` is triggered inside the real-time listener `_setupUserListener` without checking for ongoing writes:
   ```dart
   65:         if (userModel.inviteCode.isEmpty) {
   66:           final squadService = SquadService();
   67:           squadService.generateUniqueInviteCode().then((code) async {
   68:             userModel.inviteCode = code;
   69:             await _firestoreService.saveUser(userModel);
   70:           });
   71:         }
   ```
2. **Invite lookup outside transactions**:
   In `lib/services/squad_service.dart` (lines 296–328), `joinSquadByInviteCode` resolves the inviter and squad ID outside the transaction block:
   ```dart
   304:       final inviterUid = await findUserByInviteCode(code);
   ...
   307:       final inviterDoc = await _users.doc(inviterUid).get();
   ...
   316:       final success = await joinSquad(...);
   ```

### E. Memory Leaks (Lifecycle Issues)
In `lib/main.dart` (lines 30–44), `SquadProvider` is initialized globally in the root `MultiProvider`:
```dart
39:         ChangeNotifierProvider(
40:           create: (_) => SquadProvider(),
41:         ),
```
Since it is never disposed, the sub-listeners in `SquadProvider` (lines 77–120 in `squad_provider.dart`) on the squad document and league summary document are never cancelled when a user signs out, leading to background stream memory leaks and console log flood of `permission-denied` errors.

### F. Rebuilds and Layout/Paint Thrashing (Performance Bottlenecks)
In `lib/screens/ocean_race_screen.dart` (lines 289–353), the ship renderer constructs `Image.network` widget and fetches remote configs inside a 60fps `AnimatedBuilder` loop:
```dart
289:       return AnimatedBuilder(
290:         animation: _bobController,
291:         builder: (context, child) {
...
341:                     child: Image.network(
342:                       ship.imageUrl,
```

### G. Inactive Device-Tier Adaptive Logic (Budget Compatibility Risk)
Although `lib/presentation/screens/splash/splash_lite.dart` and `splash_mid.dart` exist to reduce visual weight for low-spec devices, the actual `SplashScreen` in `lib/presentation/screens/splash/splash_screen.dart` loads heavy Lottie assets (`assets/images/robot.json` on line 139) and `flutter_animate` configurations unconditionally, bypassing `DeviceTierService`.

---

## 2. Logic Chain

### A. Caching & Data Loss
1. **Fact**: `UserModelAdapter` omits fields like `cityBuildings` (layout data) and `subjectLevels` (course progress) during binary read/writes to Hive.
2. **Fact**: `_loadUserFromCache()` in `AuthProvider` populates `_currentUser` from Hive on app startup.
3. **Inference**: On app startup, the user's progress and buildings layout will be loaded as empty or defaulted (`cityBuildings = []`, `subjectLevels = {}`, `characterStage = 1`).
4. **Inference**: If the user is offline, they will see a blank town and reset progress. If they complete a lesson in this offline state and the app triggers a save, the blank layout and reset fields will be written to the DB, corrupting their profile.

### B. Synchronization & Stale-Read-Overwrites
1. **Fact**: Cloud Firestore listeners push real-time server snapshots.
2. **Fact**: Local offline progress (e.g. earned XP or subtracted hearts) written while offline only queues in Firestore's write cache.
3. **Fact**: Re-establishing connection triggers the Firestore listener with the *server state* (which does not yet reflect the offline writes).
4. **Inference**: The incoming listener snapshot (stale server state) will be written to Hive, overwriting the user's local offline progress. Once the queued writes finally sync, they may conflict or cause synchronization gaps, causing the user to lose their earned progress.

### C. Security Vulnerability
1. **Fact**: Re-calculating XP sums and league standings with buffers requires write permissions to `squads` and `leagueSummaries`.
2. **Fact**: These calculations are performed client-side (`SquadService`).
3. **Inference**: This forces Firestore rules to grant write access on these paths to clients.
4. **Inference**: A malicious user can write directly to `leagueSummaries` or `squads` to bypass progress, artificially inflate XP, or alter game state.

### D. Rendering Performance
1. **Fact**: `ocean_race_screen.dart` executes calculations and rebuilds network image elements inside the `AnimatedBuilder` 60fps tick callback.
2. **Inference**: This causes high CPU usage, visual jank, and unnecessary rebuilds. On 2-4GB RAM budget devices (Snapdragon 680), it leads to frame drops (below 30fps) and triggers Android's Out-Of-Memory (OOM) killer.

---

## 3. Caveats

- We did not review the live security rules configured in the Firebase Console, as they are not stored in the workspace. However, the architectural design of `squad_service.dart` implies that rules must allow client-side write permissions to these paths.
- The Cloud Functions repository (if any) was not checked.
- We assume that the user's network connection drops are frequent, which is common in Bangladesh's mobile internet landscape.

---

## 4. Conclusion

The current Hybrid Caching and Direct-to-Firestore Architecture has high-risk gaps that will cause data loss, user profile corruption, performance jank, and security breaches. 

### Recommendations
1. **Fix Hive Serialization**: Expand `UserModelAdapter` to cover all fields in `UserModel` (e.g., using `@HiveField` annotations on all 29 fields and auto-generating the adapter).
2. **Shift Logic to Backend**: Migrate `joinSquad`, `createSquad`, and `recalculateLeagueSummary` to Firebase Cloud Functions (or Firebase Data Connect secure queries/mutations). Lock down Firestore rules:
   - `match /squads/{squadId} { allow write: if false; }`
   - `match /leagueSummaries/{leagueId} { allow write: if false; }`
3. **Prevent Race Conditions**:
   - Wrap both the invite code lookup and the squad assignment inside a single Firestore Transaction.
   - Guard asynchronous writes inside stream listeners with checking if a write is already in progress.
4. **Optimize Rendering**:
   - Cache network images using `CachedNetworkImage` and pass the image widget as a static `child` to the `AnimatedBuilder` in `ocean_race_screen.dart` so it does not rebuild the widget tree on every frame.
   - Use `RepaintBoundary` around individual ships.
5. **Enforce Device Tiering**:
   - Modify `splash_screen.dart` to branch routes: load `SplashLite` for `Tier.lite` and `SplashMid` for `Tier.mid`.

---

## 5. Verification Method

To verify these issues:

1. **Hive Serialization Check**:
   - Turn off Internet access.
   - Save user progress (e.g. city layout, character stage) to Hive.
   - Terminate and restart the app (still offline).
   - Observe if the city layout becomes empty and character stage resets to 1.

2. **Offline Reconnect Stale-Read Check**:
   - Disconnect the device from the network.
   - Play a level, earn XP.
   - Reconnect to the network.
   - Monitor the console logs to see if the real-time listener fires with the old server data and overwrites the Hive state before local writes are synced.

3. **Performance/Framerate Profiling**:
   - Run the app on a budget device (2-4GB RAM).
   - Open the `OceanRaceScreen`.
   - Measure frame rendering times using Flutter Performance Tool. Observe frame drops (jank) caused by layout thrashing inside `AnimatedBuilder`.
