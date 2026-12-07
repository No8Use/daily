import 'dart:io';

import 'package:daily/data/database/app_database.dart';
import 'package:daily/utils/date_utils.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PomodoroRepository {
  PomodoroRepository(this.db);

  final AppDatabase db;

  Future<PomodoroSetting> getSettings() async {
    final settings = await db.select(db.pomodoroSettings).getSingleOrNull();

    if (settings != null) {
      return settings;
    }

    // Default settings
    await db.into(db.pomodoroSettings).insertOnConflictUpdate(
          const PomodoroSettingsCompanion(
            id: Value(1),
            workDurationMinutes: Value(25),
            shortBreakMinutes: Value(5),
            longBreakMinutes: Value(15),
            sessionsBeforeLongBreak: Value(4),
          ),
        );

    return db.select(db.pomodoroSettings).getSingle();
  }

  Future<void> saveSettings({
    required int workDurationMinutes,
    required int shortBreakMinutes,
    required int longBreakMinutes,
    required int sessionsBeforeLongBreak,
  }) async {
    await db.into(db.pomodoroSettings).insertOnConflictUpdate(
          PomodoroSettingsCompanion(
            id: const Value(1),
            workDurationMinutes: Value(workDurationMinutes),
            shortBreakMinutes: Value(shortBreakMinutes),
            longBreakMinutes: Value(longBreakMinutes),
            sessionsBeforeLongBreak: Value(sessionsBeforeLongBreak),
          ),
        );
  }

  Future<String?> getBackgroundImagePath() async {
    final appDir = await getApplicationDocumentsDirectory();
    final file = File(p.join(appDir.path, 'pomodoro_bg_img'));
    if (await file.exists()) {
      return file.path;
    }
    return null;
  }

  Future<String> saveBackgroundImage(String sourcePath) async {
    final appDir = await getApplicationDocumentsDirectory();
    final targetFile = File(p.join(appDir.path, 'pomodoro_bg_img'));
    final sourceFile = File(sourcePath);
    await sourceFile.copy(targetFile.path);
    return targetFile.path;
  }

  Future<void> clearBackgroundImage() async {
    final appDir = await getApplicationDocumentsDirectory();
    final targetFile = File(p.join(appDir.path, 'pomodoro_bg_img'));
    if (await targetFile.exists()) {
      await targetFile.delete();
    }
  }

  Future<int> logCompletedSession({
    required DateTime completedAt,
    required int durationMinutes,
    String description = '',
  }) async {
    return db.into(db.pomodoroLogs).insert(
          PomodoroLogsCompanion.insert(
            completedAt: completedAt,
            durationMinutes: durationMinutes,
            description: Value(description.trim()),
          ),
        );
  }

  Future<List<PomodoroLog>> getTodayLogs() async {
    final startOfDay = AppDateUtils.today;
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return (db.select(db.pomodoroLogs)
          ..where((t) =>
              t.completedAt.isBiggerOrEqualValue(startOfDay) &
              t.completedAt.isSmallerThanValue(endOfDay))
          ..orderBy([(t) => OrderingTerm.desc(t.completedAt)]))
        .get();
  }

  Future<void> updateLogDescription({
    required int logId,
    required String description,
  }) async {
    await (db.update(db.pomodoroLogs)..where((t) => t.id.equals(logId))).write(
      PomodoroLogsCompanion(
        description: Value(description.trim()),
      ),
    );
  }
}
