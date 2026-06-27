import 'dart:convert';
import 'dart:io';

import 'package:pathfinder/models/subject_models.dart';

void main() {
  final files = ['assets/images/physics.json', 'assets/images/math.json'];
  
  for (final file in files) {
    try {
      final content = File(file).readAsStringSync();
      final List<dynamic> rawData = json.decode(content);
      
      final units = rawData
          .map((u) => UnitModel.fromMap(u as Map<String, dynamic>))
          .toList();
          
      print('Parsed $file successfully.');
    } catch (e, st) {
      print('Error parsing $file: $e\n$st');
    }
  }
}
