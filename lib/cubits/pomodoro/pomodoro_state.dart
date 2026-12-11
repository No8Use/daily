import 'package:daily/data/database/app_database.dart';
import 'package:equatable/equatable.dart';

enum PomodoroMode { work, shortBreak, longBreak }

enum PomodoroStatus { idle, running, paused }

class PomodoroState extends Equatable {
  const PomodoroState({
    required this.mode,
    required this.status,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.completedCycles,
    required this.workDurationMinutes,
    required this.shortBreakMinutes,
    required this.longBreakMinutes,
    required this.sessionsBeforeLongBreak,
    required this.todayLogs,
    required this.sessionElapsedSeconds,
    required this.isSessionActive,
    this.backgroundImagePath,
    this.errorMessage,
  });

  factory PomodoroState.initial() {
    return const PomodoroState(
      mode: PomodoroMode.work,
      status: PomodoroStatus.idle,
      remainingSeconds: 25 * 60,
      totalSeconds: 25 * 60,
      completedCycles: 0,
      workDurationMinutes: 25,
      shortBreakMinutes: 5,
      longBreakMinutes: 15,
      sessionsBeforeLongBreak: 4,
      todayLogs: [],
      sessionElapsedSeconds: 0,
      isSessionActive: false,
      backgroundImagePath: null,
    );
  }

  final PomodoroMode mode;
  final PomodoroStatus status;
  final int remainingSeconds;
  final int totalSeconds;
  final int completedCycles;
  final int workDurationMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int sessionsBeforeLongBreak;
  final List<PomodoroLog> todayLogs;
  final int sessionElapsedSeconds;
  final bool isSessionActive;
  final String? backgroundImagePath;
  final String? errorMessage;

  int get todayCompletedCount => todayLogs.length;

  bool get hasBackgroundImage =>
      backgroundImagePath != null && backgroundImagePath!.isNotEmpty;

  double get progress {
    if (totalSeconds == 0) return 0;
    return (totalSeconds - remainingSeconds) / totalSeconds;
  }

  String get remainingFormatted {
    final minutes = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get sessionElapsedFormatted {
    final hours = sessionElapsedSeconds ~/ 3600;
    final minutes = (sessionElapsedSeconds % 3600) ~/ 60;
    final seconds = sessionElapsedSeconds % 60;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  PomodoroState copyWith({
    PomodoroMode? mode,
    PomodoroStatus? status,
    int? remainingSeconds,
    int? totalSeconds,
    int? completedCycles,
    int? workDurationMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? sessionsBeforeLongBreak,
    List<PomodoroLog>? todayLogs,
    int? sessionElapsedSeconds,
    bool? isSessionActive,
    Object? backgroundImagePath = _unspecified,
    String? errorMessage,
  }) {
    return PomodoroState(
      mode: mode ?? this.mode,
      status: status ?? this.status,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      completedCycles: completedCycles ?? this.completedCycles,
      workDurationMinutes: workDurationMinutes ?? this.workDurationMinutes,
      shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
      longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
      sessionsBeforeLongBreak:
          sessionsBeforeLongBreak ?? this.sessionsBeforeLongBreak,
      todayLogs: todayLogs ?? this.todayLogs,
      sessionElapsedSeconds:
          sessionElapsedSeconds ?? this.sessionElapsedSeconds,
      isSessionActive: isSessionActive ?? this.isSessionActive,
      backgroundImagePath: backgroundImagePath == _unspecified
          ? this.backgroundImagePath
          : (backgroundImagePath as String?),
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        mode,
        status,
        remainingSeconds,
        totalSeconds,
        completedCycles,
        workDurationMinutes,
        shortBreakMinutes,
        longBreakMinutes,
        sessionsBeforeLongBreak,
        todayLogs,
        sessionElapsedSeconds,
        isSessionActive,
        backgroundImagePath,
        errorMessage,
      ];
}

const Object _unspecified = Object();
