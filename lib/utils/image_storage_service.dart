import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Handles local storage operations for images and files.
class ImageStorageService {
  static const String _pomodoroBgFileName = 'pomodoro_bg_img';

  Future<String?> getPomodoroBackgroundImagePath() async {
    final appDir = await getApplicationDocumentsDirectory();
    final file = File(p.join(appDir.path, _pomodoroBgFileName));
    if (await file.exists()) {
      return file.path;
    }
    return null;
  }

  Future<String> savePomodoroBackgroundImage(String sourcePath) async {
    final appDir = await getApplicationDocumentsDirectory();
    final targetFile = File(p.join(appDir.path, _pomodoroBgFileName));
    final sourceFile = File(sourcePath);
    await sourceFile.copy(targetFile.path);
    return targetFile.path;
  }

  Future<void> clearPomodoroBackgroundImage() async {
    final appDir = await getApplicationDocumentsDirectory();
    final targetFile = File(p.join(appDir.path, _pomodoroBgFileName));
    if (await targetFile.exists()) {
      await targetFile.delete();
    }
  }
}
