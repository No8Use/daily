import 'dart:developer';

import 'package:daily/data/database/app_database.dart';
import 'package:daily/utils/date_utils.dart';
import 'package:daily/utils/image_storage_service.dart';
import 'package:drift/drift.dart';

class PomodoroRepository {
  PomodoroRepository(
    this.db, {
    ImageStorageService? imageStorageService,
  }) : _imageStorage = imageStorageService ?? ImageStorageService();

  final AppDatabase db;
  final ImageStorageService _imageStorage;

  Future<PomodoroSetting> getSettings() async {
    final settings = await db.select(db.pomodoroSettings).getSingleOrNull();

    if (settings != null) {
      return settings;
    }

    // Default settings
    await db.into(db.pomodoroSettings).insert(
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
    final existing = await db.select(db.pomodoroSettings).getSingleOrNull();

    if (existing == null) {
      await db.into(db.pomodoroSettings).insert(
            PomodoroSettingsCompanion(
              id: const Value(1),
              workDurationMinutes: Value(workDurationMinutes),
              shortBreakMinutes: Value(shortBreakMinutes),
              longBreakMinutes: Value(longBreakMinutes),
              sessionsBeforeLongBreak: Value(sessionsBeforeLongBreak),
            ),
          );
    } else {
      await db.update(db.pomodoroSettings).write(
            PomodoroSettingsCompanion(
              workDurationMinutes: Value(workDurationMinutes),
              shortBreakMinutes: Value(shortBreakMinutes),
              longBreakMinutes: Value(longBreakMinutes),
              sessionsBeforeLongBreak: Value(sessionsBeforeLongBreak),
            ),
          );
    }
  }

  Future<String?> getBackgroundImagePath() =>
      _imageStorage.getPomodoroBackgroundImagePath();

  Future<String> saveBackgroundImage(String sourcePath) =>
      _imageStorage.savePomodoroBackgroundImage(sourcePath);

  Future<void> clearBackgroundImage() =>
      _imageStorage.clearPomodoroBackgroundImage();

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
