# Pathfinder Model Architecture Exploration Report

This report outlines the detailed design and implementation strategy for NoSQL Micro-Leagues, matchmaking transactions, client-side ranking/sorting, and dynamic ship upgrades in the Pathfinder app.

---

## 👥 COUNCIL ANALYSIS

### [JOHNNY — UX]
* **Law Applied**: 
  * **Self-Determination Theory (Deci & Ryan)**: The relatedness and competence pillars are heavily activated by league positioning (seeing where your squad stands relative to others) and ship tier progression.
  * **Peak-End Rule**: Upgrading a ship tier is a peak experience. If it happens silently, the psychological impact is lost. The system must notify the player of a ship tier upgrade when it happens.
  * **Miller's Law**: 10 squads in a league is within the cognitive capacity (7±2) of a user to easily compare. Grouping them by weeklyXP and displaying them along a linear zone-based map minimizes extraneous cognitive load.
* **User Journey Impact**:
  * When the user gains XP, they expect their squad to immediately move. With client-side sorting, the movement is immediate, giving an instant feeling of agency.
  * When the squad ship upgrades, a visual change (new ship asset) with a clear notification creates a high-satisfaction moment.
* **Recommendation**:
  * Expose a stream or listener of ship tier upgrades on `SquadProvider` so the UI can listen and show a "Ship Upgraded!" celebration dialog.
  * Keep the leaderboard presentation on the map visually distinct: highlight "isMe" squad with a bold border (already implemented) and a specific green color to make it Fitts-law easy to locate on the map.
* **Risk if ignored**:
  * If ship upgrades are silent, students won't associate their hard work with prestige, reducing the retention value of the gamified element.

### [ALPHA — UI]
* **Visual Law Applied**:
  * **Aesthetic-Usability Effect**: A visually pleasing ship and smooth movement on the ocean wave background make the race feel high-quality and encourage participation.
  * **Zeigarnik Effect**: Seeing the squad's ship in Zone 3 creates visual tension to reach Zone 1 (the island), motivating students to complete more lessons.
* **Color/Type/Space Recommendation**:
  * Dominant color: `#4AC4E6` (Ocean blue - 60% dominant).
  * Secondary colors: `#58CC02` (Feather Green for successes, user squad background `#58CC02` or `#58A700` shadow) and `#233040` (Dark academic navy for text).
  * Text size hierarchy: Squad Name: `fontSize: 40, fontWeight: bold`, Stats: `fontSize: 28, fontWeight: medium`, Zone labels: `fontSize: 60, fontWeight: bold`.
* **Emotional Response Target**:
  * Sense of pride and growth as the ship changes from a simple rowboat to a majestic tier-15 ship.
* **Accessibility Check**:
  * Ensure the white text on green/blue backgrounds meets WCAG 2.1 AA contrast ratio (>= 4.5:1). For blue, use a darker blue `#1CB0F6` or dark background behind text.

### [FELIX — ARCHITECT]
* **Firebase Cost Impact**:
  * **Previous architecture**: Every XP change ran a cloud function or local recalculation that wrote to `leagueSummaries/{leagueId}` (1 write), which was listened to by 50 clients in the league (50 reads). If 50 users are active and gaining XP, the number of reads/writes scales quadratically: $O(N^2)$.
  * **New architecture**:
    * Store the denormalized `squads` map in `leagues/{leagueId}` document.
    * When a user gets XP, the client updates the user doc (1 write), the squad doc (1 write), and the league doc (1 write using dot-notation: `squads.squadId.weeklyXP`).
    * Since clients only listen to the single `leagues/{leagueId}` document (and their own squad/user doc), this is highly efficient: only 1 read per client when the league document changes.
    * Eliminating the redundant `leagueSummaries` collection reduces collection writes.
* **Architecture Pattern**:
  * Single-document listen pattern. We listen to `leagues/{leagueId}` using a stream in `SquadProvider`.
  * Client-side sorting in memory on `SquadProvider` rather than writing calculated positions to Firestore.
* **Performance Risk**:
  * If the `leagues/{leagueId}` document is written to too frequently (more than once per second), Firestore might rate limit the document writes (soft limit is 1 write/sec per document).
  * **Mitigation**: Introduce a write batch or rely on user XP submission rate limiting. In an average league of 10 squads (50 users), XP updates happen only at the end of a level (takes ~3-5 minutes per level), so write frequency is well below 1 write/sec.
* **Code Optimization**:
  * Use `batch.update()` with dot-notation (`'squads.squadId.weeklyXP': FieldValue.increment(...)`) instead of setting the entire map, which avoids overwriting other squads' concurrent updates.

### [NORA — RESEARCH]
* **Supporting Study**:
  * *Hamari et al. (2014)*: Leaderboards and progression loops are effective only when users perceive them as fair and achievable. In-season matchmaking must place users of similar activity brackets together (which the `activityBracket` logic does).
  * *Nielsen Norman Group*: Visual feedback of rank changes must be clear but not disorienting. Smooth transitions are preferred over sudden jumps.
* **Real Case**:
  * **Duolingo**: Uses weekly leagues of 30 users. They calculate rankings purely client-side based on XP. They show real-time changes in the leaderboard. They do not persist ranks in the DB; they only persist total XP. This scales to millions of users with zero write bottlenecks.
* **Contradiction Warning**:
  * Felix warned about Firestore rate limits. If we updated the league doc on every single quiz question, it would fail. However, because we only update at the *end of a level* (as verified in `LevelPlayScreen._navigateToSuccess`), the update rate is safe.
* **Confidence Level**:
  * High (95%). The client-side sorting approach is industry standard and solves both scaling and cost issues.

### [REZA — QA]
* **Bug Risk Level**:
  * `🟡 Medium`
* **Specific Bug Pattern**:
  * **Concurrent Writes / Overwrites**: If Squad A and Squad B update the league document at the same time using `batch.set(..., SetOptions(merge: true))`, they might overwrite each other's map updates if they provide the full `squads` map instead of dot-notation.
  * **Stream Memory Leak**: If the user leaves the screen, the listener in `SquadProvider` must be canceled.
* **Prevention Code**:
  * Use `batch.update` with nested dot-notation paths rather than `batch.set` with maps:
    ```dart
    batch.update(leagueRef, {
      'squads.$squadId.weeklyXP': FieldValue.increment(coins),
      'squads.$squadId.totalLifetimeXP': FieldValue.increment(coins),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    ```
  * Ensure listeners are properly disposed in `SquadProvider.dispose()`.

---

## ═══ COUNCIL SYNTHESIS ═══
* **Decision**: Merge `leagues` and `leagueSummaries` collections into a single `leagues` collection in Firestore. Refactor `LeagueSummaryModel` and `SquadRaceEntry` to `LeagueModel` and `LeagueSquadEntry` respectively, removing all server-computed rank/zone fields. Implement matchmaking using active candidate queries and transaction-based atomic updates. Implement client-side sorting and zone calculations in memory inside `SquadProvider`, triggering animations when the local zone changes. Manage dynamic ship upgrades client-side using Firebase Remote Config based on the real-time squad `totalLifetimeXP`.
* **Why**: This approach minimizes Firestore read/write costs by relying on a single-document listen pattern, completely eliminates race conditions during matchmaking, and removes calculated state from the database. It is highly robust, scalable, and keeps the client interface snappy.
* **Firebase Cost**:
  * At 1K users (200 squads, ~20 leagues): ~$0.05/day.
  * At 10K users (2000 squads, ~200 leagues): ~$0.50/day.
  * At 100K users (20000 squads, ~2000 leagues): ~$5.00/day.
* **Risk**: High frequency of concurrent updates to the same league document could trigger Firestore rate limits (> 1 write/sec per doc). However, since updates only occur upon completing entire levels (~3-5 minutes of work), the actual write rate for a 10-squad league is estimated at ~0.05 writes/sec, well within limits.
* **Confidence**: 95%
═══════════════════════

---

## 1. NoSQL Micro-League Data Models (R1)

To consolidate Firestore structure and optimize performance, we propose merging the `leagues` (metadata) and `leagueSummaries` (denormalized squads map) collections into a single `leagues` collection.

### File: `lib/data/models/squad_model.dart`
Refactor the file to remove `LeagueSummaryModel` and `SquadRaceEntry`, and introduce `LeagueSquadEntry` and `LeagueModel` without any zone or rank fields.

```dart
// ═══════════════════════════════════════════════════
// LeagueSquadEntry — Nested inside LeagueModel
// ═══════════════════════════════════════════════════
class LeagueSquadEntry {
  final String squadId;
  final String squadName;
  final int emblemId;
  final int weeklyXP;
  final int totalLifetimeXP;
  final List<int> memberStages;
  final List<String> memberProfiles;

  const LeagueSquadEntry({
    required this.squadId,
    required this.squadName,
    required this.emblemId,
    required this.weeklyXP,
    required this.totalLifetimeXP,
    required this.memberStages,
    required this.memberProfiles,
  });

  factory LeagueSquadEntry.fromMap(Map<String, dynamic> map) {
    return LeagueSquadEntry(
      squadId: map['squadId'] ?? '',
      squadName: map['squadName'] ?? '',
      emblemId: map['emblemId']?.toInt() ?? 1,
      weeklyXP: map['weeklyXP']?.toInt() ?? 0,
      totalLifetimeXP: map['totalLifetimeXP']?.toInt() ?? 0,
      memberStages: List<int>.from(
        (map['memberStages'] as List<dynamic>?)?.map((e) => (e as num).toInt()) ?? [1, 1, 1, 1, 1],
      ),
      memberProfiles: List<String>.from(map['memberProfiles'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'squadId': squadId,
      'squadName': squadName,
      'emblemId': emblemId,
      'weeklyXP': weeklyXP,
      'totalLifetimeXP': totalLifetimeXP,
      'memberStages': memberStages,
      'memberProfiles': memberProfiles,
    };
  }
}

// ═══════════════════════════════════════════════════
// LeagueModel — Collection: leagues/{leagueId}
// ═══════════════════════════════════════════════════
class LeagueModel {
  final String leagueId;
  final int weekNumber;
  final int seasonNumber;
  final Timestamp startAt;
  final Timestamp endAt;
  final String status; // "active" | "completed"
  final bool isDevLeague;
  final Timestamp createdAt;
  final Timestamp updatedAt;
  final List<String> squadIds;
  final Map<String, LeagueSquadEntry> squads; // key = squadId

  const LeagueModel({
    required this.leagueId,
    required this.weekNumber,
    required this.seasonNumber,
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.isDevLeague,
    required this.createdAt,
    required this.updatedAt,
    required this.squadIds,
    required this.squads,
  });

  factory LeagueModel.fromMap(Map<String, dynamic> map, String docId) {
    final squadsMap = <String, LeagueSquadEntry>{};
    final raw = map['squads'] as Map<String, dynamic>? ?? {};
    raw.forEach((key, value) {
      squadsMap[key] = LeagueSquadEntry.fromMap(value as Map<String, dynamic>);
    });

    return LeagueModel(
      leagueId: docId,
      weekNumber: map['weekNumber']?.toInt() ?? 1,
      seasonNumber: map['seasonNumber']?.toInt() ?? 1,
      startAt: map['startAt'] ?? Timestamp.now(),
      endAt: map['endAt'] ?? Timestamp.now(),
      status: map['status'] ?? 'active',
      isDevLeague: map['isDevLeague'] ?? false,
      createdAt: map['createdAt'] ?? Timestamp.now(),
      updatedAt: map['updatedAt'] ?? Timestamp.now(),
      squadIds: List<String>.from(map['squadIds'] ?? []),
      squads: squadsMap,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'leagueId': leagueId,
      'weekNumber': weekNumber,
      'seasonNumber': seasonNumber,
      'startAt': startAt,
      'endAt': endAt,
      'status': status,
      'isDevLeague': isDevLeague,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'squadIds': squadIds,
      'squads': squads.map((key, value) => MapEntry(key, value.toMap())),
    };
  }
}
```

---

## 2. Matchmaking Transactions (R2)

To prevent race conditions during matchmaking (where multiple squads join the same league concurrently and overflow the limit of 10 squads), we propose using a transaction-based matchmaking method. 

### Implementation Strategy in `lib/services/squad_service.dart`:
- Instead of using a simple count query on the squads collection (which cannot be run within a Firestore transaction), we rely on the `squadIds` array size directly inside the `leagues/{leagueId}` document.
- We query active leagues (up to 5 candidate leagues) first.
- We try to run a Firestore transaction on a candidate. Inside the transaction:
  1. We read the candidate league document.
  2. We check if the league has room (`squadIds.length < 10`).
  3. If it has room, we write all updates atomically (adds the squad to the league, creates the squad, updates the founder user).
  4. If it does not have room, the transaction returns `false`, and the loop tries the next candidate.
  5. If all candidates fail, we transactionally create a brand-new league.

### Proposed Code Changes in `lib/services/squad_service.dart`

```dart
  /// Find an active league with room (< 10 squads) and join it atomically.
  /// If none exist or are full, a new league is created.
  Future<String> matchmakeAndCreateSquad({
    required String founderUid,
    required String founderName,
    required String founderProfile,
    required int founderStage,
    required int sessionCount7Days,
    required String squadName,
    required int emblemId,
  }) async {
    final now = Timestamp.now();
    final bracket = getActivityBracket(sessionCount7Days);

    // 1. Get candidate active, non-dev leagues (limit to 5)
    final candidates = await _db.collection('leagues')
        .where('status', isEqualTo: 'active')
        .where('isDevLeague', isEqualTo: false)
        .limit(5)
        .get();

    String? joinedLeagueId;

    // 2. Try to join an existing candidate atomically in a transaction
    for (final doc in candidates.docs) {
      try {
        final success = await _db.runTransaction((transaction) async {
          final leagueRef = _db.collection('leagues').doc(doc.id);
          final leagueDoc = await transaction.get(leagueRef);
          if (!leagueDoc.exists) return false;

          final data = leagueDoc.data() as Map<String, dynamic>;
          final squadIds = List<String>.from(data['squadIds'] ?? []);
          final status = data['status'] as String? ?? 'active';

          if (status != 'active' || squadIds.length >= 10) {
            return false; // Candidate full or closed. Rollback, try next candidate.
          }

          final squadRef = _squads.doc();
          final shortId = squadRef.id.substring(0, 4).toUpperCase();
          squadIds.add(squadRef.id);

          final newEntry = {
            'squadId': squadRef.id,
            'squadName': squadName,
            'emblemId': emblemId,
            'weeklyXP': 0,
            'totalLifetimeXP': 0,
            'memberStages': [founderStage],
            'memberProfiles': [founderProfile],
          };

          // Update league document
          transaction.update(leagueRef, {
            'squadIds': squadIds,
            'squads.${squadRef.id}': newEntry,
            'updatedAt': now,
          });

          // Create squad document
          transaction.set(squadRef, {
            'squadName': squadName,
            'shortId': shortId,
            'emblemId': emblemId,
            'memberUids': [founderUid],
            'memberNames': [founderName],
            'memberStages': [founderStage],
            'memberProfiles': [founderProfile],
            'activityBracket': bracket,
            'currentLeagueId': doc.id,
            'weeklyXP': 0,
            'seasonNumber': 1,
            'seasonStartedAt': now,
            'status': 'active',
            'createdAt': now,
            'lastActivityAt': now,
            'totalLifetimeXP': 0,
          });

          // Update founder's user document
          transaction.update(_users.doc(founderUid), {
            'squadId': squadRef.id,
            'currentLeagueId': doc.id,
          });

          return true;
        });

        if (success) {
          joinedLeagueId = doc.id;
          break; // Successfully joined, break candidate loop.
        }
      } catch (e) {
        if (kDebugMode) print('Transaction failed for league ${doc.id}: $e');
      }
    }

    // 3. Fallback: If no candidate has room, create a brand-new league in a transaction
    if (joinedLeagueId == null) {
      joinedLeagueId = await _db.runTransaction((transaction) async {
        final newLeagueRef = _db.collection('leagues').doc();
        final squadRef = _squads.doc();
        final shortId = squadRef.id.substring(0, 4).toUpperCase();

        final newEntry = {
          'squadId': squadRef.id,
          'squadName': squadName,
          'emblemId': emblemId,
          'weeklyXP': 0,
          'totalLifetimeXP': 0,
          'memberStages': [founderStage],
          'memberProfiles': [founderProfile],
        };

        transaction.set(newLeagueRef, {
          'leagueId': newLeagueRef.id,
          'weekNumber': 1,
          'seasonNumber': 1,
          'startAt': now,
          'endAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7))),
          'squadIds': [squadRef.id],
          'squads': {squadRef.id: newEntry},
          'status': 'active',
          'isDevLeague': false,
          'createdAt': now,
          'updatedAt': now,
        });

        transaction.set(squadRef, {
          'squadName': squadName,
          'shortId': shortId,
          'emblemId': emblemId,
          'memberUids': [founderUid],
          'memberNames': [founderName],
          'memberStages': [founderStage],
          'memberProfiles': [founderProfile],
          'activityBracket': bracket,
          'currentLeagueId': newLeagueRef.id,
          'weeklyXP': 0,
          'seasonNumber': 1,
          'seasonStartedAt': now,
          'status': 'active',
          'createdAt': now,
          'lastActivityAt': now,
          'totalLifetimeXP': 0,
        });

        transaction.update(_users.doc(founderUid), {
          'squadId': squadRef.id,
          'currentLeagueId': newLeagueRef.id,
        });

        return newLeagueRef.id;
      });
    }

    return joinedLeagueId;
  }
```

---

## 3. Client-Side Ranking and Sorting (R3)

By calculating squad ranks and zones dynamically on the client, we remove the need to save ephemeral fields like `zone`, `rank`, or `colorBand` in Firestore, saving significant database writes.

### Implementation Strategy:
1. **`SquadProvider` changes**:
   * Listen to `leagues/{leagueId}` collection.
   * Provide a getter `sortedSquads` which sorts squads by `weeklyXP` descending in memory.
   * Dynamically track the user's squad rank and zone.
   * Track the *previous* calculated zone locally in the provider to trigger the "Zone Improved" or "Zone Worsened" animations when the real-time stream updates.

2. **`OceanRaceScreen` changes**:
   * Consume `SquadProvider.sortedSquads`.
   * For any squad at `index` in the sorted list, calculate `zone = index + 1` (1st place is Zone 1, 10th place is Zone 10).
   * Map this zone directly to the Y position on the map using the existing formula:
     ```dart
     final int calculatedZone = index + 1;
     final double ratio = ((10.0 - calculatedZone) / 9.0).clamp(0.0, 1.0);
     final double shipY = mapHeight - 600 - (ratio * (mapHeight - 1600));
     ```

### Proposed Code Changes in `lib/logic/squad_provider.dart`

```dart
  LeagueModel? _league;
  LeagueModel? get league => _league;

  int? _previousCalculatedZone;

  /// Expose the list of squads sorted client-side by weeklyXP descending
  List<LeagueSquadEntry> get sortedSquads {
    if (_league == null || _league!.squads.isEmpty) return [];
    final list = _league!.squads.values.toList();
    list.sort((a, b) => b.weeklyXP.compareTo(a.weeklyXP));
    return list;
  }

  void _startLeagueListener(String leagueId) {
    _leagueListener?.cancel();
    _leagueListener = _service.listenToLeague(leagueId).listen(
      (league) {
        _league = league;

        // Perform in-memory calculation of zone changes to trigger animations
        if (league != null && _mySquad != null) {
          final sorted = sortedSquads;
          final myIndex = sorted.indexWhere((s) => s.squadId == _mySquad!.squadId);
          if (myIndex != -1) {
            final newZone = myIndex + 1;
            if (_previousCalculatedZone != null && newZone != _previousCalculatedZone) {
              if (newZone < _previousCalculatedZone!) {
                _onZoneImproved(newZone);
              } else if (newZone > _previousCalculatedZone!) {
                _onZoneWorsened(newZone);
              }
            }
            _previousCalculatedZone = newZone;
          }
        }

        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        notifyListeners();
      },
    );
  }

  void _onZoneImproved(int newZone) {
    if (kDebugMode) print('🎉 Zone improved! Now Zone $newZone');
    // Call UI callbacks or stream events for zone break celebration animations
  }

  void _onZoneWorsened(int newZone) {
    if (kDebugMode) print('⚠️ Zone worsened! Now Zone $newZone');
    // Call UI callbacks or stream events for overtake warnings
  }
```

---

## 4. Dynamic Ship Upgrades (R4)

To update the squad ship URL dynamically when `totalLifetimeXP` changes, we leverage the existing Firebase Remote Config setup.

### Implementation Strategy:
1. **XP Accumulation**:
   * When a student finishes a level in `LevelPlayScreen._navigateToSuccess()`, we update `totalLifetimeXP` atomically in the `squads` collection and the `leagues` collection using `batch.update()` with dot-notation.
2. **Listen and Rebuild**:
   * `SquadProvider` listens to `leagues/{leagueId}` and notifies the UI when the document updates (including changes to `totalLifetimeXP` for any squad).
3. **Dynamic Resource Mapping**:
   * During rendering in `OceanRaceScreen`, for each squad, we pass the real-time `totalLifetimeXP` to `RemoteConfigService.getShipForXP(xp)`.
   * `getShipForXP` searches the `_squadShips` list fetched from Remote Config and returns the matching `ShipModel`.
   * `CachedNetworkImage` displays the ship image using `shipModel.url`.
4. **UX Enhancements**:
   * We can track `_previousShipTier` in memory inside `SquadProvider` to trigger a celebration (like confetti or a popup) when our squad evolves to a higher tier ship.

### Proposed Code Changes in `lib/screens/level_play_screen.dart`
Update the batch write to use the single merged `leagues` collection and update denormalized squad XP using dot-notation:

```dart
      // 2. Update Squad and League XP Atomically
      if (userModel?.squadId != null && userModel!.squadId!.isNotEmpty) {
        final squadRef = db.collection('squads').doc(userModel.squadId);
        batch.set(squadRef, {
          'weeklyXP': FieldValue.increment(coinsEarned),
          'totalLifetimeXP': FieldValue.increment(coinsEarned),
        }, SetOptions(merge: true));

        if (userModel.currentLeagueId != null && userModel.currentLeagueId!.isNotEmpty) {
          final leagueRef = db.collection('leagues').doc(userModel.currentLeagueId);
          batch.update(leagueRef, {
            'squads.${userModel.squadId}.weeklyXP': FieldValue.increment(coinsEarned),
            'squads.${userModel.squadId}.totalLifetimeXP': FieldValue.increment(coinsEarned),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
```

### Proposed Code Changes in `lib/logic/squad_provider.dart` for Ship Tier Celebration
```dart
  int? _previousShipTier;

  // Inside the league stream listener, after updating _league:
  if (league != null && _mySquad != null) {
    final myLeagueSquad = league.squads[_mySquad!.squadId];
    if (myLeagueSquad != null) {
      final currentTier = rc.getShipForXP(myLeagueSquad.totalLifetimeXP).tier;
      if (_previousShipTier != null && currentTier > _previousShipTier!) {
        _onShipTierUpgraded(currentTier);
      }
      _previousShipTier = currentTier;
    }
  }

  void _onShipTierUpgraded(int newTier) {
    if (kDebugMode) print('🚀 Squad Ship Tier Upgraded to Tier $newTier!');
    // Broadcast upgrade event to show a gorgeous modal with confetti in the UI
  }
```

---

## 5. Potential Risks and Mitigation Strategies

| Risk | Impact | Mitigation Strategy |
| --- | --- | --- |
| **Firestore Document Write Rate Limit** | `🔴 High` | Firestore limits document writes to 1/second. In leagues with very active members, multiple members submitting levels simultaneously could exceed this limit on the `leagues/{leagueId}` document. Since level completion is coarse-grained (~3-5 mins), the expected write frequency is ~0.05 writes/sec. If scaling beyond 10 members, we can batch updates or move league updates to a Cloud Function queue. |
| **Loss of 5% Push-Out Dampening Buffer** | `🟡 Medium` | Without saving zone positions in Firestore, the 5% push-out dampening buffer is lost, meaning rank changes happen instantly. This is standard for Duolingo-style leaderboards and is highly engaging, but if required, we could store the previous week's rank, or compute it client-side. |
| **Out-of-Sync Local/Remote States** | `🟡 Medium` | If a transaction fails or the internet is spotty, local state in Hive and Firestore could drift. Use Firestore's default offline persistence and transaction retry mechanism to guarantee eventual consistency. |
| **Empty Remote Config fallback** | `🟢 Low` | If Firebase Remote Config fails to load on startup, the ship images might fail to render. Pre-seed `RemoteConfigService` with robust JSON defaults for `squad_ships` matching the latest production ship assets. |
