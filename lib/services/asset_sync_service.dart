import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/subject_models.dart';

class AssetSyncService {
  static final AssetSyncService instance = AssetSyncService._internal();
  AssetSyncService._internal();

  String? _localDirPath;

  Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _localDirPath = dir.path;
  }

  /// Check if the subject's JSON data is fully downloaded and up to date.
  Future<bool> isDataUpToDate(SubjectMetadata subject) async {
    final prefs = await SharedPreferences.getInstance();
    final cachedVersion = prefs.getInt('subject_data_version_${subject.id}') ?? 0;
    
    if (cachedVersion < subject.dataVersion) {
      return false; // Needs update
    }

    // Double check if file actually exists
    final file = File('$_localDirPath/${subject.id}_data.json');
    return await file.exists();
  }

  /// Check if the subject's sprite is fully downloaded and up to date.
  Future<bool> isSpriteUpToDate(SubjectMetadata subject) async {
    final prefs = await SharedPreferences.getInstance();
    final cachedVersion = prefs.getInt('subject_sprite_version_${subject.id}') ?? 0;
    
    if (cachedVersion < subject.spriteVersion) {
      return false; // Needs update
    }

    // If it's a remote sprite, check if it exists
    if (subject.spriteUrl.startsWith('http')) {
      final spriteFile = File('$_localDirPath/${subject.id}_sprite.webp');
      return await spriteFile.exists();
    }

    return true; // Local asset sprite
  }

  /// Get list of subjects that need their sprites updated
  Future<List<SubjectMetadata>> getPendingSpriteUpdates(List<SubjectMetadata> allSubjects) async {
    List<SubjectMetadata> pending = [];
    for (var subject in allSubjects) {
      if (!(await isSpriteUpToDate(subject))) {
        pending.add(subject);
      }
    }
    return pending;
  }

  /// Get local JSON file if exists, else null
  Future<File?> getLocalJsonFile(SubjectMetadata subject) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/${subject.id}_data.json');
    if (await file.exists()) return file;
    return null;
  }

  /// Get local Sprite file if exists, else null
  Future<File?> getLocalSpriteFile(SubjectMetadata subject) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/${subject.id}_sprite.webp');
    if (await file.exists()) return file;
    return null;
  }

  /// Get local Sprite path if exists synchronously
  String? getLocalSpritePathSync(SubjectMetadata subject) {
    if (_localDirPath == null) return null;
    final file = File('$_localDirPath/${subject.id}_sprite.webp');
    if (file.existsSync()) return file.path;
    return null;
  }

  /// Get local JSON path if exists synchronously
  String? getLocalJsonPathSync(SubjectMetadata subject) {
    if (_localDirPath == null) return null;
    final file = File('$_localDirPath/${subject.id}_data.json');
    if (file.existsSync()) return file.path;
    return null;
  }

  /// Downloads JSON for a subject
  Future<void> downloadSubjectData(
    SubjectMetadata subject, {
    required Function(double) onProgress,
  }) async {
    try {
      final jsonFile = File('$_localDirPath/${subject.id}_data.json.tmp');
      await _downloadFile(subject.dataUrl, jsonFile, onProgress);

      final finalJson = File('$_localDirPath/${subject.id}_data.json');
      if (await jsonFile.exists()) {
        await jsonFile.rename(finalJson.path);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('subject_data_version_${subject.id}', subject.dataVersion);
      
    } catch (e) {
      debugPrint("Error downloading subject data: $e");
      rethrow;
    }
  }

  /// Downloads Sprites for multiple subjects
  Future<void> downloadSprites(
    List<SubjectMetadata> subjects, {
    required Function(double) onProgress,
  }) async {
    try {
      if (subjects.isEmpty) return;
      
      double totalItems = subjects.length.toDouble();
      int completed = 0;

      for (var subject in subjects) {
        if (subject.spriteUrl.startsWith('http')) {
          final spriteFile = File('$_localDirPath/${subject.id}_sprite.webp.tmp');
          
          await _downloadFile(subject.spriteUrl, spriteFile, (p) {
            // Calculate overall progress
            double overall = (completed + p) / totalItems;
            onProgress(overall);
          });

          final finalSprite = File('$_localDirPath/${subject.id}_sprite.webp');
          if (await spriteFile.exists()) {
            await spriteFile.rename(finalSprite.path);
          }
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('subject_sprite_version_${subject.id}', subject.spriteVersion);
        
        completed++;
        onProgress(completed / totalItems);
      }
    } catch (e) {
      debugPrint("Error downloading sprites: $e");
      rethrow;
    }
  }

  Future<void> _downloadFile(String url, File targetFile, Function(double) onProgress) async {
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);

      if (response.statusCode != 200) {
        throw Exception("Failed to download file from $url");
      }

      final contentLength = response.contentLength ?? 0;
      int downloadedLength = 0;
      
      final sink = targetFile.openWrite();
      
      await for (final chunk in response.stream) {
        sink.add(chunk);
        downloadedLength += chunk.length;
        if (contentLength > 0) {
          onProgress(downloadedLength / contentLength);
        }
      }
      await sink.close();
    } finally {
      client.close();
    }
  }
}
