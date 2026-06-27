import 'package:cloud_firestore/cloud_firestore.dart';

// ═══════════════════════════════════════════════════
// SquadModel — Collection: squads/{squadId}
// ═══════════════════════════════════════════════════
class SquadModel {
  final String squadId;
  final String squadName;
  final String shortId;            // 4-char suffix e.g. "AB3F" → display as "#AB3F"
  final int emblemId;              // 1–10 preset emblem index
  final List<String> memberUids;   // exactly 5 UIDs
  final List<String> memberNames;  // denormalized for display
  final List<int> memberStages;    // character stage per member [1,2,3,...]
  final List<String> memberProfiles; // profile image URLs
  final String activityBracket;   // "A" | "B" | "C"
  final String currentLeagueId;
  final int weeklyXP;
  final int seasonNumber;
  final Timestamp seasonStartedAt;
  final String status;             // "active" | "dead" | "merged"
  final Timestamp createdAt;
  final Timestamp lastActivityAt;  // For dead-squad detection
  final int totalLifetimeXP;       // Never resets, determines ship tier
  final String shipUrl;            // Legacy: kept for backward compat
  final int shipLevel;             // NEW: integer level, resolved to URL via ShipConfigService

  /// Full display name shown in leaderboard, e.g. "দুরন্ত বাজপাখি #AB3F"
  String get displayName => shortId.isNotEmpty ? '$squadName #$shortId' : squadName;

  const SquadModel({
    required this.squadId,
    required this.squadName,
    this.shortId = '',
    required this.emblemId,
    required this.memberUids,
    required this.memberNames,
    required this.memberStages,
    required this.memberProfiles,
    required this.activityBracket,
    required this.currentLeagueId,
    required this.weeklyXP,
    required this.seasonNumber,
    required this.seasonStartedAt,
    required this.status,
    required this.createdAt,
    this.totalLifetimeXP = 0,
    this.shipUrl = '',
    this.shipLevel = 1,
    Timestamp? lastActivityAt,
  }) : lastActivityAt = lastActivityAt ?? createdAt;

  factory SquadModel.fromMap(Map<String, dynamic> map, String docId) {
    final now = Timestamp.now();
    return SquadModel(
      squadId: docId,
      squadName: map['squadName'] ?? '',
      shortId: map['shortId'] ?? '',
      emblemId: map['emblemId']?.toInt() ?? 1,
      memberUids: List<String>.from(map['memberUids'] ?? []),
      memberNames: List<String>.from(map['memberNames'] ?? []),
      memberStages: List<int>.from(
        (map['memberStages'] as List<dynamic>?)?.map((e) => (e as num).toInt()) ?? [],
      ),
      memberProfiles: List<String>.from(map['memberProfiles'] ?? []),
      activityBracket: map['activityBracket'] ?? 'B',
      currentLeagueId: map['currentLeagueId'] ?? '',
      weeklyXP: map['weeklyXP']?.toInt() ?? 0,
      seasonNumber: map['seasonNumber']?.toInt() ?? 1,
      seasonStartedAt: map['seasonStartedAt'] ?? now,
      status: map['status'] ?? 'active',
      createdAt: map['createdAt'] ?? now,
      lastActivityAt: (map['lastActivityAt'] as Timestamp?) ?? now,
      totalLifetimeXP: map['totalLifetimeXP']?.toInt() ?? 0,
      shipUrl: map['shipUrl'] ?? '',
      shipLevel: map['shipLevel']?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'squadName': squadName,
      'shortId': shortId,
      'emblemId': emblemId,
      'memberUids': memberUids,
      'memberNames': memberNames,
      'memberStages': memberStages,
      'memberProfiles': memberProfiles,
      'activityBracket': activityBracket,
      'currentLeagueId': currentLeagueId,
      'weeklyXP': weeklyXP,
      'seasonNumber': seasonNumber,
      'seasonStartedAt': seasonStartedAt,
      'status': status,
      'createdAt': createdAt,
      'lastActivityAt': lastActivityAt,
      'totalLifetimeXP': totalLifetimeXP,
      'shipUrl': shipUrl,
      'shipLevel': shipLevel,
    };
  }

  SquadModel copyWith({
    String? squadName,
    int? emblemId,
    List<String>? memberUids,
    List<String>? memberNames,
    List<int>? memberStages,
    List<String>? memberProfiles,
    String? activityBracket,
    String? currentLeagueId,
    int? weeklyXP,
    int? seasonNumber,
    Timestamp? seasonStartedAt,
    String? status,
    int? totalLifetimeXP,
    String? shipUrl,
    int? shipLevel,
  }) {
    return SquadModel(
      squadId: squadId,
      squadName: squadName ?? this.squadName,
      emblemId: emblemId ?? this.emblemId,
      memberUids: memberUids ?? this.memberUids,
      memberNames: memberNames ?? this.memberNames,
      memberStages: memberStages ?? this.memberStages,
      memberProfiles: memberProfiles ?? this.memberProfiles,
      activityBracket: activityBracket ?? this.activityBracket,
      currentLeagueId: currentLeagueId ?? this.currentLeagueId,
      weeklyXP: weeklyXP ?? this.weeklyXP,
      seasonNumber: seasonNumber ?? this.seasonNumber,
      seasonStartedAt: seasonStartedAt ?? this.seasonStartedAt,
      status: status ?? this.status,
      createdAt: createdAt,
      totalLifetimeXP: totalLifetimeXP ?? this.totalLifetimeXP,
      shipUrl: shipUrl ?? this.shipUrl,
      shipLevel: shipLevel ?? this.shipLevel,
    );
  }
}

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
  final String shipUrl;  // legacy — kept for backward compat
  final int shipLevel;   // NEW: integer level, resolved to URL via ShipConfigService

  const LeagueSquadEntry({
    required this.squadId,
    required this.squadName,
    required this.emblemId,
    required this.weeklyXP,
    required this.totalLifetimeXP,
    required this.memberStages,
    required this.memberProfiles,
    this.shipUrl = '',
    this.shipLevel = 1,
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
      shipUrl: map['shipUrl'] ?? '',
      shipLevel: map['shipLevel']?.toInt() ?? 1,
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
      'shipUrl': shipUrl,
      'shipLevel': shipLevel,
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
