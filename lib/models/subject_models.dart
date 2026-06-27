// lib/models/subject_models.dart
// Data classes for parsing subject JSON files (physics.json, chemistry.json, etc.)

import 'dart:ui';
import 'level_play_models.dart';

class LevelModel {
  final String id;
  final String title;
  final int order;
  final int estimatedTimeMin;
  final List<PlayNode> basics;
  final List<PlayNode> quiz;
  bool isUnlocked;
  bool isCompleted;

  LevelModel({
    required this.id,
    required this.title,
    required this.order,
    this.estimatedTimeMin = 10,
    this.basics = const [],
    this.quiz = const [],
    this.isUnlocked = false,
    this.isCompleted = false,
  });

  factory LevelModel.fromMap(Map<String, dynamic> map) {
    final rawBasics = List<dynamic>.from(map['basics'] ?? []);
    final rawQuiz = List<dynamic>.from(map['quiz'] ?? []);

    return LevelModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      order: map['order'] ?? 1,
      estimatedTimeMin: map['estimatedTimeMin'] ?? 10,
      basics: rawBasics.map((e) => PlayNode.fromMap(e as Map<String, dynamic>, isQuiz: false)).toList(),
      quiz: rawQuiz.map((e) => PlayNode.fromMap(e as Map<String, dynamic>, isQuiz: true)).toList(),
    );
  }
}

class UnitModel {
  final String id;
  final String name;
  final Color color;
  final int order;
  final int version;
  final List<LevelModel> levels;

  UnitModel({
    required this.id,
    required this.name,
    required this.color,
    required this.order,
    required this.version,
    required this.levels,
  });

  factory UnitModel.fromMap(Map<String, dynamic> map) {
    final colorHex = map['color'] ?? '#4CAF50';
    final color = _hexToColor(colorHex);

    final rawLevels = List<dynamic>.from(map['levels'] ?? []);
    final levels = rawLevels
        .map((l) => LevelModel.fromMap(l as Map<String, dynamic>))
        .toList();

    // Sort by order
    levels.sort((a, b) => a.order.compareTo(b.order));

    return UnitModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      color: color,
      order: map['order'] ?? 1,
      version: map['version'] ?? 1,
      levels: levels,
    );
  }

  static Color _hexToColor(String hex) {
    try {
      hex = hex.replaceAll('#', '');
      if (hex.length == 6) hex = 'FF$hex';
      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return const Color(0xFF4CAF50);
    }
  }
}

class SubjectMetadata {
  final String id;
  final String displayName;
  final Color color;
  final String dataUrl;
  final String spriteUrl;
  final int order;
  final int dataVersion;
  final int spriteVersion;

  SubjectMetadata({
    required this.id,
    required this.displayName,
    required this.color,
    required this.dataUrl,
    required this.spriteUrl,
    required this.order,
    this.dataVersion = 1,
    this.spriteVersion = 1,
  });

  factory SubjectMetadata.fromMap(Map<String, dynamic> map) {
    return SubjectMetadata(
      id: map['id'] ?? '',
      displayName: map['displayName'] ?? map['id'] ?? '',
      color: UnitModel._hexToColor(map['color'] ?? '#58CC02'),
      dataUrl: map['dataUrl'] ?? '',
      spriteUrl: map['spriteUrl'] ?? 'assets/images/Spritesheet.webp',
      order: map['order'] ?? 99,
      dataVersion: map['dataVersion'] ?? 1,
      spriteVersion: map['spriteVersion'] ?? 1,
    );
  }
}
