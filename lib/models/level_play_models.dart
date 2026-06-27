// lib/models/level_play_models.dart


abstract class PlayNode {
  final String id;
  PlayNode({required this.id});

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
          return UnknownNode(id: map['id'] ?? 'unknown', type: type ?? 'unknown');
      }
    }
  }
}

class ConceptNode extends PlayNode {
  final String type; // usually 'text'
  final String title;
  final String definition;
  final String explanation;
  final String? imageUrl;
  final String? imageAlt;

  ConceptNode({
    required super.id,
    required this.type,
    required this.title,
    required this.definition,
    required this.explanation,
    this.imageUrl,
    this.imageAlt,
  });

  factory ConceptNode.fromMap(Map<String, dynamic> map) {
    final dynamic content = map['content'];
    
    String definition = '';
    String explanation = '';
    Map<String, dynamic>? imageMap;

    if (content is String) {
      definition = content;
    } else if (content is Map) {
      definition = content['definition'] ?? '';
      explanation = content['explanation'] ?? '';
      final img = content['image'];
      if (img is Map) {
        imageMap = Map<String, dynamic>.from(img);
      }
    }
    
    return ConceptNode(
      id: map['id'] ?? '',
      type: map['type'] ?? 'text',
      title: map['title'] ?? '',
      definition: definition,
      explanation: explanation,
      imageUrl: imageMap?['url'],
      imageAlt: imageMap?['alt'],
    );
  }
}

abstract class QuizNode extends PlayNode {
  final String type;
  final String question;
  final int marksIfCorrect;
  final int penaltyIfWrong;
  final String? explainIfWrong;

  QuizNode({
    required super.id,
    required this.type,
    required this.question,
    required this.marksIfCorrect,
    required this.penaltyIfWrong,
    this.explainIfWrong,
  });
}

class McqOption {
  final String id;
  final String text;
  McqOption({required this.id, required this.text});

  factory McqOption.fromMap(Map<String, dynamic> map) {
    return McqOption(
      id: map['id'] ?? '',
      text: map['text'] ?? '',
    );
  }
}

class McqNode extends QuizNode {
  final String? imageUrl;
  final List<McqOption> options;
  final String correctOptionId;
  final bool shuffleOptions;

  McqNode({
    required super.id,
    required super.type,
    required super.question,
    required super.marksIfCorrect,
    required super.penaltyIfWrong,
    super.explainIfWrong,
    this.imageUrl,
    required this.options,
    required this.correctOptionId,
    this.shuffleOptions = false,
  });

  factory McqNode.fromMap(Map<String, dynamic> map) {
    final optionsRaw = List<dynamic>.from(map['options'] ?? []);
    final options = optionsRaw.map((e) => McqOption.fromMap(e as Map<String, dynamic>)).toList();
    
    return McqNode(
      id: map['id'] ?? '',
      type: map['type'] ?? 'mcq',
      question: map['question'] ?? '',
      marksIfCorrect: map['marksIfCorrect'] ?? 5,
      penaltyIfWrong: map['penaltyIfWrong'] ?? -1,
      explainIfWrong: map['explainIfWrong'],
      imageUrl: map['image'],
      options: options,
      correctOptionId: map['correctOptionId'] ?? '',
      shuffleOptions: map['shuffleOptions'] ?? false,
    );
  }
}

class DragWordsNode extends QuizNode {
  final List<String> wordPool;
  final String targetAnswer;
  final List<String> hints;

  DragWordsNode({
    required super.id,
    required super.type,
    required super.question,
    required super.marksIfCorrect,
    required super.penaltyIfWrong,
    super.explainIfWrong,
    required this.wordPool,
    required this.targetAnswer,
    required this.hints,
  });

  factory DragWordsNode.fromMap(Map<String, dynamic> map) {
    return DragWordsNode(
      id: map['id'] ?? '',
      type: map['type'] ?? 'drag_words',
      question: map['question'] ?? '',
      marksIfCorrect: map['marksIfCorrect'] ?? 5,
      penaltyIfWrong: map['penaltyIfWrong'] ?? -1,
      explainIfWrong: map['explainIfWrong'],
      wordPool: List<String>.from(map['wordPool'] ?? []),
      targetAnswer: map['targetAnswer'] ?? '',
      hints: List<String>.from(map['hints'] ?? []),
    );
  }
}

class DragWordsDashNode extends QuizNode {
  final String text;
  final List<String> options;

  DragWordsDashNode({
    required super.id,
    required super.type,
    required super.question,
    required super.marksIfCorrect,
    required super.penaltyIfWrong,
    super.explainIfWrong,
    required this.text,
    required this.options,
  });

  String get targetAnswer => text.replaceAll('[[', '').replaceAll(']]', '');

  factory DragWordsDashNode.fromMap(Map<String, dynamic> map) {
    return DragWordsDashNode(
      id: map['id'] ?? '',
      type: map['type'] ?? 'drag_words_dash',
      question: map['question'] ?? '',
      marksIfCorrect: map['marksIfCorrect'] ?? 5,
      penaltyIfWrong: map['penaltyIfWrong'] ?? -1,
      explainIfWrong: map['explainIfWrong'],
      text: map['text'] ?? '',
      options: List<String>.from(map['options'] ?? []),
    );
  }
}

class UnknownNode extends PlayNode {
  final String type;
  UnknownNode({required super.id, required this.type});
}
