import 'dart:convert';
import 'dart:io';

void main() {
  final files = ['assets/images/physics.json', 'assets/images/math.json'];
  
  for (final file in files) {
    try {
      final content = File(file).readAsStringSync();
      final data = json.decode(content);
      
      final units = data['units'] as List<dynamic>? ?? [];
      for (final unit in units) {
        final levels = unit['levels'] as List<dynamic>? ?? [];
        for (final level in levels) {
          final levelId = level['id'];
          
          final basics = level['basics'] as List<dynamic>? ?? [];
          for (final b in basics) {
            try {
              final content = b['content'];
              if (content is! Map && content != null) {
                print('Error in $file, level $levelId: basics content is not Map, it is ${content.runtimeType} -> $content');
              }
              final imageMap = (content is Map) ? content['image'] : null;
              if (imageMap != null && imageMap is! Map) {
                print('Error in $file, level $levelId: image is not Map, it is ${imageMap.runtimeType} -> $imageMap');
              }
            } catch (e) {
              print('Error in $file, level $levelId, basics: $e');
            }
          }
          
          final quiz = level['quiz'] as List<dynamic>? ?? [];
          for (final q in quiz) {
            try {
              final type = q['type'];
              if (type == 'mcq' || type == 'image_mcq') {
                final options = q['options'] as List<dynamic>? ?? [];
                for (final opt in options) {
                  final optId = opt['id'];
                }
              }
            } catch (e) {
              print('Error in $file, level $levelId, quiz type ${q['type']}: $e\n$q');
            }
          }
        }
      }
      print('Parsed $file successfully.');
    } catch (e, st) {
      print('Error parsing $file: $e\n$st');
    }
  }
}
