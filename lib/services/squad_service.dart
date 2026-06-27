import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../data/models/squad_model.dart';

// ═══════════════════════════════════════════════════
// SquadService — All Firestore operations for squads
// ═══════════════════════════════════════════════════
class SquadService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Collections ──────────────────────────────────
  CollectionReference get _squads => _db.collection('squads');
  CollectionReference get _users => _db.collection('users');

  // ─────────────────────────────────────────────────
  // INVITE CODE
  // ─────────────────────────────────────────────────

  /// Generate a unique 6-char alphanumeric invite code.
  /// Checks Firestore for collisions (rare but possible).
  Future<String> generateUniqueInviteCode() async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no I,O,0,1 (confusing)
    final rng = Random.secure();

    for (int attempt = 0; attempt < 10; attempt++) {
      final code = List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
      final existing = await _users
          .where('inviteCode', isEqualTo: code)
          .limit(1)
          .get();
      if (existing.docs.isEmpty) return code;
    }
    // Fallback: timestamp-based (extremely unlikely to reach here)
    return DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase().substring(0, 6);
  }

  /// Find a user by their invite code. Returns uid or null.
  Future<String?> findUserByInviteCode(String code) async {
    try {
      final result = await _users
          .where('inviteCode', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();
      if (result.docs.isEmpty) return null;
      return result.docs.first.id;
    } catch (e) {
      if (kDebugMode) print('findUserByInviteCode error: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────────
  // SQUAD MATCHMAKING & CREATION
  // ─────────────────────────────────────────────────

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
    required String tier,
  }) async {
    final now = Timestamp.now();
    final bracket = getActivityBracket(sessionCount7Days);

    // 1. Get candidate active, non-dev leagues (limit to 5)
    final candidates = await _db.collection('leagues')
        .where('status', isEqualTo: 'active')
        .where('isDevLeague', isEqualTo: false)
        .where('tier', isEqualTo: tier)
        .where('memberCount', isLessThan: 10)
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
            'shipUrl': '',
          };

          // Update league document
          transaction.update(leagueRef, {
            'squadIds': squadIds,
            'squads.${squadRef.id}': newEntry,
            'updatedAt': now,
            'memberCount': FieldValue.increment(1),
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
            'shipUrl': '',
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
    joinedLeagueId ??= await _db.runTransaction((transaction) async {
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
          'shipUrl': '',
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
          'tier': tier,
          'memberCount': 1,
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
          'shipUrl': '',
        });

        transaction.update(_users.doc(founderUid), {
          'squadId': squadRef.id,
          'currentLeagueId': newLeagueRef.id,
        });

        return newLeagueRef.id;
      });

    return joinedLeagueId ?? '';
  }

  // ─────────────────────────────────────────────────
  // LEAGUE MANAGEMENT
  // ─────────────────────────────────────────────────

  /// Checks if the squad's current league is expired.
  /// If it is, migrates the squad to a new league and returns the new league ID.
  Future<String> checkAndMigrateLeague(String squadId, String currentLeagueId) async {
    try {
      if (currentLeagueId.isEmpty) return currentLeagueId;
      
      final leagueDoc = await _db.collection('leagues').doc(currentLeagueId).get();
      if (!leagueDoc.exists) return currentLeagueId;

      final endAt = leagueDoc.data()?['endAt'] as Timestamp?;
      // Added a 5-minute buffer just to be safe
      if (endAt != null && endAt.toDate().isBefore(DateTime.now().subtract(const Duration(minutes: 5)))) {
        // LEAGUE EXPIRED! Time to migrate.
        return await _migrateSquadToNewLeague(squadId);
      }
      
      return currentLeagueId;
    } catch (e) {
      if (kDebugMode) print('checkAndMigrateLeague error: $e');
      return currentLeagueId;
    }
  }

  Future<String> _migrateSquadToNewLeague(String squadId) async {
    try {
      int finalRank = 1;
      String tier = 'Bronze';
      List<Map<String, dynamic>> podium = [];
      Map<String, dynamic>? mySquadData;
      
      final squadDocPre = await _squads.doc(squadId).get();
      if (squadDocPre.exists) {
        final squadDataPre = squadDocPre.data() as Map<String, dynamic>?;
        final oldLeagueId = squadDataPre?['currentLeagueId'] as String?;
        if (oldLeagueId != null && oldLeagueId.isNotEmpty) {
          final oldLeagueDoc = await _db.collection('leagues').doc(oldLeagueId).get();
          if (oldLeagueDoc.exists) {
            tier = oldLeagueDoc.data()?['tier'] as String? ?? 'Bronze';
            final squadsMap = oldLeagueDoc.data()?['squads'] as Map<String, dynamic>? ?? {};
            final list = squadsMap.values.toList();
            list.sort((a, b) => (b['weeklyXP'] ?? 0).compareTo(a['weeklyXP'] ?? 0));
            final myIndex = list.indexWhere((s) => s['squadId'] == squadId);
            if (myIndex != -1) finalRank = myIndex + 1;
            
            for (int i = 0; i < 3 && i < list.length; i++) {
              podium.add({
                'squadName': list[i]['squadName'],
                'shipUrl': list[i]['shipUrl'],
                'weeklyXP': list[i]['weeklyXP'],
                'rank': i + 1,
              });
            }
            if (myIndex != -1) {
              mySquadData = {
                'squadName': list[myIndex]['squadName'],
                'shipUrl': list[myIndex]['shipUrl'],
                'weeklyXP': list[myIndex]['weeklyXP'],
                'rank': myIndex + 1,
              };
            }
          }
        }
      }

      // 1. Get candidate active, non-dev leagues (limit to 5)
      final candidates = await _db.collection('leagues')
          .where('status', isEqualTo: 'active')
          .where('isDevLeague', isEqualTo: false)
          .where('tier', isEqualTo: tier)
          .where('memberCount', isLessThan: 10)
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

            final squadRef = _squads.doc(squadId);
            final squadDoc = await transaction.get(squadRef);
            if (!squadDoc.exists) return false;

            final squadData = squadDoc.data() as Map<String, dynamic>;
            final members = List<String>.from(squadData['memberUids'] ?? []);
            final memberStages = List<int>.from(squadData['memberStages'] ?? []);
            final memberProfiles = List<String>.from(squadData['memberProfiles'] ?? []);

            squadIds.add(squadId);

            final newEntry = {
              'squadId': squadId,
              'squadName': squadData['squadName'] ?? '',
              'emblemId': squadData['emblemId'] ?? 1,
              'weeklyXP': 0, // Reset weekly XP on league migration
              'totalLifetimeXP': squadData['totalLifetimeXP'] ?? 0,
              'memberStages': memberStages,
              'memberProfiles': memberProfiles,
              'shipUrl': squadData['shipUrl'] ?? '',
            };

            // Update league document
            transaction.update(leagueRef, {
              'squadIds': squadIds,
              'squads.$squadId': newEntry,
              'updatedAt': FieldValue.serverTimestamp(),
              'memberCount': FieldValue.increment(1),
            });

            // Update squad document
            transaction.update(squadRef, {
              'currentLeagueId': doc.id,
              'weeklyXP': 0,
            });

            // Update members' currentLeagueId, weeklyXP, and last result
            for (final uid in members) {
              transaction.update(_users.doc(uid), {
                'currentLeagueId': doc.id,
                'weeklyXP': 0,
                'lastLeagueResult': {
                  'rank': finalRank,
                  'tier': tier,
                  'seen': false,
                  'podium': podium,
                  'mySquad': mySquadData,
                }
              });
            }

            return true;
          });

          if (success) {
            joinedLeagueId = doc.id;
            break; // Successfully joined, break candidate loop.
          }
        } catch (e) {
          if (kDebugMode) print('Migration transaction failed for league ${doc.id}: $e');
        }
      }

      // 3. Fallback: If no candidate has room, create a brand-new league in a transaction
      joinedLeagueId ??= await _db.runTransaction((transaction) async {
          final newLeagueRef = _db.collection('leagues').doc();
          final squadRef = _squads.doc(squadId);
          final squadDoc = await transaction.get(squadRef);
          if (!squadDoc.exists) throw Exception('Squad not found');

          final squadData = squadDoc.data() as Map<String, dynamic>;
          final members = List<String>.from(squadData['memberUids'] ?? []);
          final memberStages = List<int>.from(squadData['memberStages'] ?? []);
          final memberProfiles = List<String>.from(squadData['memberProfiles'] ?? []);

          final newEntry = {
            'squadId': squadId,
            'squadName': squadData['squadName'] ?? '',
            'emblemId': squadData['emblemId'] ?? 1,
            'weeklyXP': 0,
            'totalLifetimeXP': squadData['totalLifetimeXP'] ?? 0,
            'memberStages': memberStages,
            'memberProfiles': memberProfiles,
            'shipUrl': squadData['shipUrl'] ?? '',
          };

          transaction.set(newLeagueRef, {
            'leagueId': newLeagueRef.id,
            'weekNumber': 1,
            'seasonNumber': 1,
            'startAt': Timestamp.now(),
            'endAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7))),
            'squadIds': [squadId],
            'squads': {squadId: newEntry},
            'status': 'active',
            'isDevLeague': false,
            'createdAt': Timestamp.now(),
            'updatedAt': Timestamp.now(),
            'tier': tier,
            'memberCount': 1,
          });

          transaction.update(squadRef, {
            'currentLeagueId': newLeagueRef.id,
            'weeklyXP': 0,
          });

          for (final uid in members) {
            transaction.update(_users.doc(uid), {
              'currentLeagueId': newLeagueRef.id,
              'weeklyXP': 0,
              'lastLeagueResult': {
                'rank': finalRank,
                'tier': tier,
                'seen': false,
                'podium': podium,
                'mySquad': mySquadData,
              }
            });
          }

          return newLeagueRef.id;
        });

      return joinedLeagueId ?? '';
    } catch (e) {
      if (kDebugMode) print('_migrateSquadToNewLeague error: $e');
      rethrow;
    }
  }

  /// Get squad by ID. Returns null if not found.
  Future<SquadModel?> getSquad(String squadId) async {
    try {
      final doc = await _squads.doc(squadId).get();
      if (!doc.exists || doc.data() == null) return null;
      return SquadModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    } catch (e) {
      if (kDebugMode) print('getSquad error: $e');
      return null;
    }
  }

  /// Listen to squad changes in real-time.
  Stream<SquadModel?> listenToSquad(String squadId) {
    return _squads.doc(squadId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return SquadModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  /// Join an existing squad (for auto-fill or friend invite).
  /// Does NOT allow joining if squad already has 5 members.
  Future<bool> joinSquad({
    required String squadId,
    required String uid,
    required String name,
    required String profile,
    required int characterStage,
  }) async {
    try {
      await _db.runTransaction((tx) async {
        final squadRef = _squads.doc(squadId);
        final squadDoc = await tx.get(squadRef);
        if (!squadDoc.exists) throw Exception('Squad not found');

        final data = squadDoc.data() as Map<String, dynamic>;
        final memberUids = List<String>.from(data['memberUids'] ?? []);
        final memberNames = List<String>.from(data['memberNames'] ?? []);
        final leagueId = data['currentLeagueId'] as String? ?? '';
        final memberStages = List<int>.from(data['memberStages'] ?? []);
        final memberProfiles = List<String>.from(data['memberProfiles'] ?? []);

        // Dev mode: allow 5 members; Production: max 5
        const maxMembers = 5;
        if (memberUids.length >= maxMembers) {
          throw Exception('Squad is full');
        }

        memberUids.add(uid);
        memberNames.add(name);
        memberStages.add(characterStage);
        memberProfiles.add(profile);

        tx.update(squadRef, {
          'memberUids': memberUids,
          'memberNames': memberNames,
          'memberStages': memberStages,
          'memberProfiles': memberProfiles,
        });

        tx.update(_users.doc(uid), {
          'squadId': squadId,
          if (leagueId.isNotEmpty) 'currentLeagueId': leagueId,
        });

        if (leagueId.isNotEmpty) {
          final leagueRef = _db.collection('leagues').doc(leagueId);
          tx.update(leagueRef, {
            'squads.$squadId.memberStages': memberStages,
            'squads.$squadId.memberProfiles': memberProfiles,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });
      return true;
    } catch (e) {
      if (kDebugMode) print('joinSquad error: $e');
      return false;
    }
  }

  /// Join a squad using an invite code (which is the Squad's Document ID).
  Future<String?> joinSquadByInviteCode({
    required String code,
    required String uid,
    required String name,
    required String profile,
    required int characterStage,
  }) async {
    try {
      final targetSquadId = code.trim();
      if (targetSquadId.isEmpty) throw Exception('Invalid invite code');

      final squadDoc = await _squads.doc(targetSquadId).get();
      if (!squadDoc.exists) throw Exception('Squad not found');

      final success = await joinSquad(
        squadId: targetSquadId,
        uid: uid,
        name: name,
        profile: profile,
        characterStage: characterStage,
      );
      return success ? targetSquadId : null;
    } catch (e) {
      if (kDebugMode) print('joinSquadByInviteCode error: $e');
      return null;
    }
  }

  /// ⚠️ ANTI-PATTERN — FORBIDDEN in production. DO NOT USE.
  ///
  /// This function reads EVERY member's user document to sum XP.
  /// With 5 members = 5 extra reads per XP update.
  /// At 10K users × 3 levels/day × 5 reads = 150K extra reads/day = ~$2.70/month wasted.
  ///
  /// Instead, use WriteBatch + FieldValue.increment() in level_play_screen.dart.
  /// The squad's weeklyXP and totalLifetimeXP are updated atomically in the
  /// same batch as the user's XP, with zero extra reads.
  @Deprecated('Use WriteBatch + FieldValue.increment() in level_play_screen.dart instead')
  Future<void> recalculateSquadXP(String squadId) async {
    try {
      final squadDoc = await _squads.doc(squadId).get();
      if (!squadDoc.exists) return;
      
      final squadData = squadDoc.data() as Map<String, dynamic>;
      final memberUids = List<String>.from(squadData['memberUids'] ?? []);
      
      int totalXP = 0;
      for (final uid in memberUids) {
        final doc = await _users.doc(uid).get();
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          totalXP += (data['weeklyXP'] as num?)?.toInt() ?? 0;
        }
      }
      await _squads.doc(squadId).update({'weeklyXP': totalXP});
    } catch (e) {
      if (kDebugMode) print('recalculateSquadXP error: $e');
    }
  }

  // ─────────────────────────────────────────────────
  // LEAGUE — one-time fetch (COST RULE: no onSnapshot)
  // ─────────────────────────────────────────────────

  /// Fetch league document once. Use instead of listenToLeague().
  /// Cost: 1 read per call. Called on page open + after level complete.
  Future<LeagueModel?> getLeagueOnce(String leagueId) async {
    try {
      final doc = await _db.collection('leagues').doc(leagueId).get();
      if (!doc.exists || doc.data() == null) return null;
      return LeagueModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    } catch (e) {
      if (kDebugMode) print('getLeagueOnce error: $e');
      return null;
    }
  }

  /// Listen to league changes in real-time.
  /// ⚠️ DEPRECATED — Do NOT use on the league page (too expensive at scale).
  /// Use getLeagueOnce() instead. This method is kept only for dev/testing.
  Stream<LeagueModel?> listenToLeague(String leagueId) {
    return _db.collection('leagues').doc(leagueId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return LeagueModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  // ─────────────────────────────────────────────────
  // ACTIVITY BRACKET
  // ─────────────────────────────────────────────────

  /// Determine activity bracket based on sessions in last 7 days.
  /// A = 3+ sessions/day average | B = 1-2/day | C = <1/day
  String getActivityBracket(int sessionCount7Days) {
    if (sessionCount7Days >= 21) return 'A'; // 3+ per day
    if (sessionCount7Days >= 7) return 'B';  // 1-2 per day
    return 'C';                               // casual
  }

  // ─────────────────────────────────────────────────
  // DEV MODE HELPERS
  // ─────────────────────────────────────────────────

  /// Create a minimal league for dev testing (works with 2+ squads).
  Future<String> createDevLeague() async {
    final leagueId = 'dev_league_${DateTime.now().millisecondsSinceEpoch}';
    await _db.collection('leagues').doc(leagueId).set({
      'leagueId': leagueId,
      'weekNumber': 1,
      'seasonNumber': 1,
      'startAt': Timestamp.now(),
      'endAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7))),
      'squadIds': [],
      'status': 'active',
      'isDevLeague': true,  // flag for Cloud Functions to skip min-squad check
    });
    return leagueId;
  }

  /// Find a random active squad with < 5 members and join it.
  Future<String?> joinRandomSquad({
    required String uid,
    required String name,
    required String profile,
    required int characterStage,
  }) async {
    try {
      // Find active squads limit 20, then filter in code since Firestore doesn't support array length queries directly.
      final candidates = await _squads
          .where('status', isEqualTo: 'active')
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      for (var doc in candidates.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final memberUids = List<String>.from(data['memberUids'] ?? []);
        if (memberUids.length < 5 && !memberUids.contains(uid)) {
          // Join this squad
          final success = await joinSquad(
            squadId: doc.id,
            uid: uid,
            name: name,
            profile: profile,
            characterStage: characterStage,
          );
          if (success) return doc.id;
        }
      }
      return null;
    } catch (e) {
      if (kDebugMode) print('joinRandomSquad error: $e');
      return null;
    }
  }
}
