import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Table: Habits (Habit templates)
class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get canceledAt => dateTime().nullable()(); // Soft delete
}

/// Table: HabitCompletions (Completion log)
class HabitCompletions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId => integer().references(Habits, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get date => dateTime()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(true))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {habitId, date},
      ];
}

/// Table: Tasks (Tasks associated with specific dates)
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
}

/// Table: Notes (General notes with optional check date)
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get needCheckDate => dateTime().nullable()();
}

/// Table: DailyReviews (Daily ratings and summaries)
class DailyReviews extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime().unique()();
  TextColumn get description => text()();
  IntColumn get rating => integer()(); // Range 1..10
}

/// Life calendar configuration.
class LifeCalendarSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  DateTimeColumn get birthDate => dateTime()();

  IntColumn get targetAge => integer().withDefault(const Constant(80))();

  DateTimeColumn get startedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (id = 1)',
    'CHECK (target_age > 0)',
  ];
}

/// Reviews for completed weeks.
class WeeklyReviews extends Table {
  IntColumn get id => integer().autoIncrement()();

  DateTimeColumn get weekStart => dateTime().unique()();

  TextColumn get description => text().withDefault(const Constant(''))();

  IntColumn get rating => integer()();

  DateTimeColumn get createdAt => dateTime()();
}

/// Table: PomodoroSettings (Pomodoro timer configuration)
class PomodoroSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get workDurationMinutes => integer().withDefault(const Constant(25))();
  IntColumn get shortBreakMinutes => integer().withDefault(const Constant(5))();
  IntColumn get longBreakMinutes => integer().withDefault(const Constant(15))();
  IntColumn get sessionsBeforeLongBreak => integer().withDefault(const Constant(4))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (id = 1)',
  ];
}

/// Table: PomodoroLogs (Completed pomodoro work session logs)
class PomodoroLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get completedAt => dateTime()();
  IntColumn get durationMinutes => integer()();
  TextColumn get description => text().withDefault(const Constant(''))();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'daily_app.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

@DriftDatabase(
  tables: [
    Habits,
    HabitCompletions,
    Tasks,
    Notes,
    DailyReviews,
    LifeCalendarSettings,
    WeeklyReviews,
    PomodoroSettings,
    PomodoroLogs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );
}
