import 'dart:convert';
import 'dart:io';

void main() {
  final files = ['assets/images/physics.json', 'assets/images/math.json'];
  for (final file in files) {
    try {
      final content = File(file).readAsStringSync();
      final List<dynamic> rawData = json.decode(content);
      
      final units = rawData.map((u) => UnitModel.fromMap(u as Map<String, dynamic>)).toList();
      print('Parsed $file successfully.');
    } catch (e, st) {
      print('Error parsing $file: $e\n$st');
    }
  }
}

class UnitModel {
  factory UnitModel.fromMap(Map<String, dynamic> map) {
    final rawLevels = List<dynamic>.from(map['levels'] ?? []);
    final levels = rawLevels.map((l) => LevelModel.fromMap(l as Map<String, dynamic>)).toList();
    return UnitModel();
  }
  UnitModel();
}

class LevelModel {
  factory LevelModel.fromMap(Map<String, dynamic> map) {
    final rawBasics = List<dynamic>.from(map['basics'] ?? []);
    final rawQuiz = List<dynamic>.from(map['quiz'] ?? []);

    rawBasics.map((e) => PlayNode.fromMap(e as Map<String, dynamic>, isQuiz: false)).toList();
    rawQuiz.map((e) => PlayNode.fromMap(e as Map<String, dynamic>, isQuiz: true)).toList();
    return LevelModel();
  }
  LevelModel();
}

abstract class PlayNode {
  factory PlayNode.fromMap(Map<String, dynamic> map, {bool isQuiz = false}) {
    if (!isQuiz) {
      return ConceptNode.fromMap(map);
    } else {
      final type = map['type'];
      switch (type) {
        case 'mcq':
        case 'image_mcq':
          return McqNode.fromMap(map);
        case 'drag_words':
          return DragWordsNode.fromMap(map);
        case 'drag_words_dash':
          return DragWordsDashNode.fromMap(map);
        default:
          return UnknownNode();
      }
    }
  }
  PlayNode();
}

class ConceptNode extends PlayNode {
  factory ConceptNode.fromMap(Map<String, dynamic> map) {
    final content = map['content'] ?? {};
    final imageMap = content['image'] as Map<String, dynamic>?;
    final def = content['definition'];
    return ConceptNode();
  }
  ConceptNode();
}

class McqNode extends PlayNode {
  factory McqNode.fromMap(Map<String, dynamic> map) {
    final optionsRaw = List<dynamic>.from(map['options'] ?? []);
    optionsRaw.map((e) => McqOption.fromMap(e as Map<String, dynamic>)).toList();
    return McqNode();
  }
  McqNode();
}

class McqOption {
  factory McqOption.fromMap(Map<String, dynamic> map) {
    return McqOption();
  }
  McqOption();
}

class DragWordsNode extends PlayNode {
  factory DragWordsNode.fromMap(Map<String, dynamic> map) {
    List<String>.from(map['wordPool'] ?? []);
    return DragWordsNode();
  }
  DragWordsNode();
}

class DragWordsDashNode extends PlayNode {
  factory DragWordsDashNode.fromMap(Map<String, dynamic> map) {
    List<String>.from(map['options'] ?? []);
    return DragWordsDashNode();
  }
  DragWordsDashNode();
}

class UnknownNode extends PlayNode {
  UnknownNode();
}
