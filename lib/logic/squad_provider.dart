import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../data/models/squad_model.dart';
import '../services/squad_service.dart';


// ═══════════════════════════════════════════════════
// SquadProvider — State management for Squad Voyage
// ═══════════════════════════════════════════════════
class SquadProvider extends ChangeNotifier {
  final SquadService _service = SquadService();

  SquadModel? _mySquad;
  LeagueModel? _league;
  bool _isLoading = false;
  bool _isRefreshingLeague = false;
  String? _error;

  int? _previousCalculatedZone;

  // COST RULE: Only own squad gets onSnapshot.
  // League data is fetched once via get() — never via listenToLeague().
  StreamSubscription<SquadModel?>? _squadListener;

  // ── Getters ──────────────────────────────────────
  SquadModel? get mySquad => _mySquad;
  LeagueModel? get league => _league;
  bool get isLoading => _isLoading;
  bool get isInSquad => _mySquad != null;
  String? get error => _error;

  /// Expose the list of squads sorted client-side by weeklyXP descending
  List<LeagueSquadEntry> get sortedSquads {
    if (_league == null || _league!.squads.isEmpty) return [];
    final list = _league!.squads.values.toList();
    list.sort((a, b) {
      final cmp = b.weeklyXP.compareTo(a.weeklyXP);
      if (cmp != 0) return cmp;
      return a.squadId.compareTo(b.squadId);
    });
    return list;
  }

  // ─────────────────────────────────────────────────
  // INITIALIZE — call when user opens Squad tab
  // ─────────────────────────────────────────────────

  Future<void> initialize({
    required String uid,
    required String? squadId,
    required String? leagueId,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Load squad data
      if (squadId != null) {
        _mySquad = await _service.getSquad(squadId);
        _startSquadListener(squadId);
      }

      // Fetch league once on page open (COST RULE: no onSnapshot on shared docs)
      String? activeLeagueId = (leagueId != null && leagueId.isNotEmpty)
          ? leagueId
          : _mySquad?.currentLeagueId;

      if (activeLeagueId != null && activeLeagueId.isNotEmpty && squadId != null) {
        activeLeagueId = await _service.checkAndMigrateLeague(squadId, activeLeagueId);
      }

      if (activeLeagueId != null && activeLeagueId.isNotEmpty) {
        await _fetchLeagueOnce(activeLeagueId); // one-time get(), not onSnapshot
      }
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('SquadProvider.initialize error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─────────────────────────────────────────────────
  // SQUAD LISTENER — onSnapshot on OWN squad ONLY
  // (COST RULE: never onSnapshot on shared league doc)
  // ─────────────────────────────────────────────────

  void _startSquadListener(String squadId) {
    _squadListener?.cancel();
    _squadListener = _service.listenToSquad(squadId).listen(
      (squad) {
        if (squad != null) {
          _mySquad = squad;
          notifyListeners();
        }
      },
      onError: (e) {
        _error = e.toString();
        if (kDebugMode) print('Squad listener error: $e');
        notifyListeners();
      },
    );
  }

  // ─────────────────────────────────────────────────
  // LEAGUE — one-time get() + manual refresh
  // Called: on page open + after each level complete
  // Cost: 1 read per call (NOT per XP update)
  // ─────────────────────────────────────────────────

  Future<void> _fetchLeagueOnce(String leagueId) async {
    try {
      _league = await _service.getLeagueOnce(leagueId);
      if (_league != null && _mySquad != null) {
        final sorted = sortedSquads;
        final myIndex = sorted.indexWhere((s) => s.squadId == _mySquad!.squadId);
        if (myIndex != -1) {
          final newZone = myIndex + 1;
          if (_previousCalculatedZone != null && newZone != _previousCalculatedZone) {
            if (newZone < _previousCalculatedZone!) {
              _onZoneImproved(newZone);
            } else if (newZone > _previousCalculatedZone!) _onZoneWorsened(newZone);
          }
          _previousCalculatedZone = newZone;
        }
      }
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('League fetch error: $e');
    }
  }

  /// Called by OceanRaceScreen pull-to-refresh AND after level complete.
  /// This is how competitors' XP stays "near real-time" without expensive onSnapshot.
  Future<void> refreshLeagueOnce() async {
    if (_isRefreshingLeague) return; // prevent double-tap
    final leagueId = _mySquad?.currentLeagueId ?? _league?.leagueId;
    if (leagueId == null || leagueId.isEmpty) return;
    _isRefreshingLeague = true;
    notifyListeners();
    await _fetchLeagueOnce(leagueId);
    _isRefreshingLeague = false;
    notifyListeners();
  }

  bool get isRefreshingLeague => _isRefreshingLeague;

  // Called when our ship moves closer to the island
  void _onZoneImproved(int newZone) {
    if (kDebugMode) {
      print('🎉 Zone improved! Now Zone $newZone');
    }
  }

  // Called when a rival overtakes our squad
  void _onZoneWorsened(int newZone) {
    if (kDebugMode) {
      print('⚠️ Zone worsened! Now Zone $newZone');
    }
  }

  // ─────────────────────────────────────────────────
  // SQUAD FORMATION — "Play First, Fill Later"
  // ─────────────────────────────────────────────────

  /// Create a squad with a user-chosen name and emblem.
  /// Automatically finds an available league or creates a new one.
  /// Handles the "league full" case transparently.
  Future<bool> createNamedSquad({
    required String uid,
    required String name,
    required String profile,
    required int characterStage,
    required int sessionCount7Days,
    required String squadName,
    required int emblemId,
    String? existingLeagueId, // pass if user already has a league
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final userData = userDoc.data() ?? {};
      final tier = userData['leagueTier'] as String? ?? 'Bronze';

      final leagueId = await _service.matchmakeAndCreateSquad(
        founderUid: uid,
        founderName: name,
        founderProfile: profile,
        founderStage: characterStage,
        sessionCount7Days: sessionCount7Days,
        squadName: squadName,
        emblemId: emblemId,
        tier: tier,
      );

      // Fetch user doc again to get the newly created squadId (if not already fetched/cached)
      final userDocAfter = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final squadId = userDocAfter.data()?['squadId'] as String?;

      if (squadId != null) {
        _mySquad = await _service.getSquad(squadId);
        _startSquadListener(squadId);
        if (leagueId.isNotEmpty) await _fetchLeagueOnce(leagueId);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('createNamedSquad error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Legacy auto-fill — kept for dev testing only.
  Future<bool> autoFillSquad({
    required String uid,
    required String name,
    required String profile,
    required int characterStage,
    required String leagueId,
    required int seasonNumber,
    required int sessionCount7Days,
  }) async {
    return createNamedSquad(
      uid: uid,
      name: name,
      profile: profile,
      characterStage: characterStage,
      sessionCount7Days: sessionCount7Days,
      squadName: 'Squad ${uid.substring(0, 4).toUpperCase()}',
      emblemId: 1,
      existingLeagueId: leagueId,
    );
  }

  // ─────────────────────────────────────────────────
  // INVITE SYSTEM
  // ─────────────────────────────────────────────────

  /// Generate a unique invite code for a user (called on first squad setup).
  Future<String> generateInviteCode() async {
    return _service.generateUniqueInviteCode();
  }

  /// Look up who sent an invite code (on signup).
  Future<String?> resolveInviteCode(String code) async {
    return _service.findUserByInviteCode(code);
  }

  /// Join a squad using an invite code.
  Future<bool> joinSquadWithInviteCode({
    required String code,
    required String uid,
    required String name,
    required String profile,
    required int characterStage,
    required String leagueId,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final targetSquadId = await _service.joinSquadByInviteCode(
        code: code,
        uid: uid,
        name: name,
        profile: profile,
        characterStage: characterStage,
      );

      if (targetSquadId != null) {
        _mySquad = await _service.getSquad(targetSquadId);
        _startSquadListener(targetSquadId);
        if (leagueId.isNotEmpty) await _fetchLeagueOnce(leagueId);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) print('joinSquadWithInviteCode error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─────────────────────────────────────────────────
  // HEARTS — daily reset check
  // ─────────────────────────────────────────────────

  /// Returns true if hearts need to be reset (new day).
  bool shouldResetHearts(DateTime? heartsResetAt) {
    if (heartsResetAt == null) return true;
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    return heartsResetAt.isBefore(todayMidnight);
  }

  // ─────────────────────────────────────────────────
  // CHARACTER EVOLUTION
  // ─────────────────────────────────────────────────

  /// Check if character evolved (call after XP update).
  /// Returns new stage if evolution happened, null otherwise.
  int? checkEvolution({required int oldStage, required int totalXP}) {
    final newStage = _computeStage(totalXP);
    if (newStage > oldStage) return newStage;
    return null;
  }

  int _computeStage(int totalXP) {
    if (totalXP >= 3000) return 3;
    if (totalXP >= 800) return 2;
    return 1;
  }

  // ─────────────────────────────────────────────────
  // SUBJECT BADGES
  // ─────────────────────────────────────────────────

  /// Check if a subject badge should be awarded.
  /// completedLevels = levels passed with accuracy >= 70%
  /// totalLevels = total levels in that subject
  bool shouldAwardBadge({
    required String subjectId,
    required List<String> currentBadges,
    required int completedLevels,
    required int totalLevels,
  }) {
    if (currentBadges.contains(subjectId)) return false; // already has it
    if (totalLevels == 0) return false;
    final percent = completedLevels / totalLevels * 100;
    return percent >= 80.0;
  }

  // ─────────────────────────────────────────────────
  // DEV TESTING
  // ─────────────────────────────────────────────────

  /// Create a dev league for local testing with few accounts.
  Future<String> createDevLeague() async {
    return _service.createDevLeague();
  }

  /// Manually trigger league summary recalculation (dev only).
  Future<void> devRecalculate(String leagueId) async {
    // League summaries are obsolete.
  }

  // ─────────────────────────────────────────────────
  // CLEANUP
  // ─────────────────────────────────────────────────

  @override
  void dispose() {
    // _leagueListener removed — no longer using onSnapshot on league docs
    _squadListener?.cancel();
    super.dispose();
  }
}
