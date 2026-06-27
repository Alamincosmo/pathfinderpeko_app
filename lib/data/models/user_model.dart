import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BuildingModel {
  String id;
  String name;
  String spriteAsset;
  int columns;
  int rows;
  int totalFrames;
  double xPercent;
  double yPercent;
  int progressFilled;
  int progressTotal;
  double sizePercent;

  BuildingModel({
    required this.id,
    required this.name,
    this.spriteAsset = 'assets/images/Spritesheet.webp',
    this.columns = 5,
    this.rows = 8,
    this.totalFrames = 40,
    required this.xPercent,
    required this.yPercent,
    this.progressFilled = 0,
    this.progressTotal = 5,
    this.sizePercent = 0.08,
  });

  factory BuildingModel.fromMap(Map<String, dynamic> map) {
    return BuildingModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      spriteAsset: map['spriteAsset'] ?? 'assets/images/Spritesheet.webp',
      columns: map['columns']?.toInt() ?? 5,
      rows: map['rows']?.toInt() ?? 8,
      totalFrames: map['totalFrames']?.toInt() ?? 40,
      xPercent: (map['xPercent'] ?? 0.50).toDouble(),
      yPercent: (map['yPercent'] ?? 0.45).toDouble(),
      progressFilled: map['progressFilled']?.toInt() ?? 0,
      progressTotal: map['progressTotal']?.toInt() ?? 5,
      sizePercent: (map['sizePercent'] ?? 0.08).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'spriteAsset': spriteAsset,
      'columns': columns,
      'rows': rows,
      'totalFrames': totalFrames,
      'xPercent': xPercent,
      'yPercent': yPercent,
      'progressFilled': progressFilled,
      'progressTotal': progressTotal,
      'sizePercent': sizePercent,
    };
  }
}

class UserModel {
  String uid;
  String name;
  String email;
  String classLevel; // Maps to 'class' in Firestore
  String dob; // 'YYYY-MM-DD'
  String gender;
  String phone;
  List<String> subjects;
  int balance;
  int hearts;
  int totalXP;
  int weeklyXP;
  int multer;
  bool isVerified;
  String currentCharacter;
  List<String> characters;
  String? currentLeagueId;
  String? leagueTier;
  Map<String, dynamic>? lastLeagueResult;
  String profile;
  String videoURL;
  DateTime createdAt;
  List<BuildingModel> cityBuildings;
  List<String> completedLevels;

  // ── Squad Voyage fields ──────────────────────────
  String? squadId;           // null = no squad yet
  int characterStage;        // 1 (base), 2 (evolved), 3 (master)
  List<String> subjectBadges; // subject IDs where completion >= 80%
  String inviteCode;         // 6-char unique invite code e.g. "PF7X2K"
  List<String> invitedFriendUids; // friends this user has invited
  String? pendingSquadInviteUid;  // uid of user who invited them (pending for next season)
  int sessionCount7Days;     // sessions in last 7 days (for heart grant validation)
  DateTime? heartsResetAt;   // when hearts were last reset to base 5

  UserModel({
    required this.uid,
    required this.name,
    this.email = '',
    this.classLevel = '',
    this.dob = '',
    this.gender = 'male',
    this.phone = '',
    this.subjects = const [],
    this.balance = 0,
    this.hearts = 5,
    this.totalXP = 0,
    this.weeklyXP = 0,
    this.multer = 1,
    this.isVerified = false,
    this.currentCharacter = 'char_1',
    this.characters = const ['char_1'],
    this.currentLeagueId,
    this.leagueTier,
    this.lastLeagueResult,
    this.profile = 'https://cdn.jsdelivr.net/gh/Mahs-X/gameAssets@main/chare/Boy.png',
    this.videoURL = 'https://cdn.jsdelivr.net/gh/Mahs-X/gameAssets@main/chare/defaultBoy.webm',
    DateTime? createdAt,
    this.cityBuildings = const [],
    this.completedLevels = const [],
    // Squad Voyage
    this.squadId,
    this.characterStage = 1,
    this.subjectBadges = const [],
    this.inviteCode = '',
    this.invitedFriendUids = const [],
    this.pendingSquadInviteUid,
    this.sessionCount7Days = 0,
    this.heartsResetAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Returns character stage (1/2/3) based on totalXP.
  /// Stage 1→2: 800 XP | Stage 2→3: 3000 XP
  int get computedCharacterStage {
    if (totalXP >= 3000) return 3;
    if (totalXP >= 800) return 2;
    return 1;
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    DateTime parsedDate = DateTime.now();
    if (map['createdAt'] != null) {
      if (map['createdAt'] is Timestamp) {
        parsedDate = (map['createdAt'] as Timestamp).toDate();
      } else if (map['createdAt'] is String) {
        parsedDate = DateTime.tryParse(map['createdAt']) ?? DateTime.now();
      }
    }

    DateTime? heartsReset;
    if (map['heartsResetAt'] != null) {
      if (map['heartsResetAt'] is Timestamp) {
        heartsReset = (map['heartsResetAt'] as Timestamp).toDate();
      }
    }

    return UserModel(
      uid: documentId,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      classLevel: map['class'] ?? '',
      dob: map['dob'] ?? '',
      gender: map['gender'] ?? 'male',
      phone: map['phone'] ?? '',
      subjects: List<String>.from(map['subjects'] ?? []),
      balance: map['balance']?.toInt() ?? 0,
      hearts: map['hearts']?.toInt() ?? 5,
      totalXP: map['totalXP']?.toInt() ?? 0,
      weeklyXP: map['weeklyXP']?.toInt() ?? 0,
      multer: map['multer']?.toInt() ?? 1,
      isVerified: map['isVerified'] ?? false,
      currentCharacter: map['currentCharacter'] ?? 'char_1',
      characters: List<String>.from(map['characters'] ?? []),
      currentLeagueId: map['currentLeagueId'],
      leagueTier: map['leagueTier'],
      lastLeagueResult: map['lastLeagueResult'] != null ? Map<String, dynamic>.from(map['lastLeagueResult']) : null,
      profile: map['profile'] ?? '',
      videoURL: map['videoURL'] ?? '',
      createdAt: parsedDate,
      cityBuildings: (map['cityBuildings'] as List<dynamic>?)
              ?.map((b) => BuildingModel.fromMap(b as Map<String, dynamic>))
              .toList() ??
          [],
      completedLevels: List<String>.from(map['completedLevels'] ?? []),
      // Squad Voyage
      squadId: map['squadId'],
      characterStage: map['characterStage']?.toInt() ?? 1,
      subjectBadges: List<String>.from(map['subjectBadges'] ?? []),
      inviteCode: map['inviteCode'] ?? '',
      invitedFriendUids: List<String>.from(map['invitedFriendUids'] ?? []),
      pendingSquadInviteUid: map['pendingSquadInviteUid'],
      sessionCount7Days: map['sessionCount7Days']?.toInt() ?? 0,
      heartsResetAt: heartsReset,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'uid': uid,
      'name': name,
      'email': email,
      'class': classLevel,
      'dob': dob,
      'gender': gender,
      'phone': phone,
      'subjects': subjects,
      'balance': balance,
      'hearts': hearts,
      'totalXP': totalXP,
      'weeklyXP': weeklyXP,
      'multer': multer,
      'isVerified': isVerified,
      'currentCharacter': currentCharacter,
      'characters': characters,
      'currentLeagueId': currentLeagueId,
      'leagueTier': leagueTier,
      if (lastLeagueResult != null) 'lastLeagueResult': lastLeagueResult,
      'profile': profile,
      'videoURL': videoURL,
      'createdAt': Timestamp.fromDate(createdAt),
      'cityBuildings': cityBuildings.map((b) => b.toMap()).toList(),
      'completedLevels': completedLevels,
      // Squad Voyage
      'characterStage': characterStage,
      'subjectBadges': subjectBadges,
      'inviteCode': inviteCode,
      'invitedFriendUids': invitedFriendUids,
      'sessionCount7Days': sessionCount7Days,
    };

    if (squadId != null) map['squadId'] = squadId;
    if (currentLeagueId != null) map['currentLeagueId'] = currentLeagueId;
    if (leagueTier != null) map['leagueTier'] = leagueTier;
    if (pendingSquadInviteUid != null) map['pendingSquadInviteUid'] = pendingSquadInviteUid;
    if (heartsResetAt != null) map['heartsResetAt'] = Timestamp.fromDate(heartsResetAt!);

    return map;
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? classLevel,
    String? dob,
    String? gender,
    String? phone,
    List<String>? subjects,
    int? balance,
    int? hearts,
    int? totalXP,
    int? weeklyXP,
    int? multer,
    bool? isVerified,
    String? currentCharacter,
    List<String>? characters,
    String? currentLeagueId,
    String? leagueTier,
    String? profile,
    String? videoURL,
    List<BuildingModel>? cityBuildings,
    List<String>? completedLevels,
    // Squad Voyage
    String? squadId,
    int? characterStage,
    List<String>? subjectBadges,
    String? inviteCode,
    List<String>? invitedFriendUids,
    String? pendingSquadInviteUid,
    int? sessionCount7Days,
    DateTime? heartsResetAt,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      classLevel: classLevel ?? this.classLevel,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      phone: phone ?? this.phone,
      subjects: subjects ?? this.subjects,
      balance: balance ?? this.balance,
      hearts: hearts ?? this.hearts,
      totalXP: totalXP ?? this.totalXP,
      weeklyXP: weeklyXP ?? this.weeklyXP,
      multer: multer ?? this.multer,
      isVerified: isVerified ?? this.isVerified,
      currentCharacter: currentCharacter ?? this.currentCharacter,
      characters: characters ?? this.characters,
      currentLeagueId: currentLeagueId ?? this.currentLeagueId,
      leagueTier: leagueTier ?? this.leagueTier,
      profile: profile ?? this.profile,
      videoURL: videoURL ?? this.videoURL,
      createdAt: createdAt,
      cityBuildings: cityBuildings ?? this.cityBuildings,
      completedLevels: completedLevels ?? this.completedLevels,
      // Squad Voyage
      squadId: squadId ?? this.squadId,
      characterStage: characterStage ?? this.characterStage,
      subjectBadges: subjectBadges ?? this.subjectBadges,
      inviteCode: inviteCode ?? this.inviteCode,
      invitedFriendUids: invitedFriendUids ?? this.invitedFriendUids,
      pendingSquadInviteUid: pendingSquadInviteUid ?? this.pendingSquadInviteUid,
      sessionCount7Days: sessionCount7Days ?? this.sessionCount7Days,
      heartsResetAt: heartsResetAt ?? this.heartsResetAt,
    );
  }
}

class UserModelAdapter extends TypeAdapter<UserModel> {
  @override
  final int typeId = 0;

  @override
  UserModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    return UserModel(
      uid: fields[0] as String? ?? '',
      name: fields[1] as String? ?? '',
      email: fields[2] as String? ?? '',
      balance: fields[3] as int? ?? 0,
      totalXP: fields[4] as int? ?? 0,
      weeklyXP: fields[5] as int? ?? 0,
      leagueTier: fields[6] as String?,
      subjects: (fields[7] as List?)?.cast<String>() ?? [],
      classLevel: fields[8] as String? ?? '',
      hearts: fields[9] as int? ?? 5,
      profile: fields[10] as String? ?? '',
      squadId: fields[11] as String?,
      currentLeagueId: fields[12] as String?,
      completedLevels: (fields[14] as List?)?.cast<String>() ?? [],
    );
  }

  @override
  void write(BinaryWriter writer, UserModel obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.uid)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.email)
      ..writeByte(3)
      ..write(obj.balance)
      ..writeByte(4)
      ..write(obj.totalXP)
      ..writeByte(5)
      ..write(obj.weeklyXP)
      ..writeByte(6)
      ..write(obj.leagueTier)
      ..writeByte(7)
      ..write(obj.subjects)
      ..writeByte(8)
      ..write(obj.classLevel)
      ..writeByte(9)
      ..write(obj.hearts)
      ..writeByte(10)
      ..write(obj.profile)
      ..writeByte(11)
      ..write(obj.squadId)
      ..writeByte(12)
      ..write(obj.currentLeagueId)
      ..writeByte(14)
      ..write(obj.completedLevels);
  }
}
