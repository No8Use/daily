import 'dart:async';

import 'package:daily/cubits/pomodoro/pomodoro_state.dart';
import 'package:daily/data/database/app_database.dart';
import 'package:daily/data/repositories/pomodoro_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PomodoroCubit extends Cubit<PomodoroState> {
  PomodoroCubit(this.repository) : super(PomodoroState.initial());

  final PomodoroRepository repository;
  Timer? _timer;

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }

  Future<void> _persistState() async {
    try {
      await repository.saveTimerState(
        workDurationMinutes: state.workDurationMinutes,
        shortBreakMinutes: state.shortBreakMinutes,
        longBreakMinutes: state.longBreakMinutes,
        sessionsBeforeLongBreak: state.sessionsBeforeLongBreak,
        sessionElapsedSeconds: state.sessionElapsedSeconds,
        isSessionActive: state.isSessionActive,
        remainingSeconds: state.remainingSeconds,
        mode: state.mode.name,
        status: state.status.name,
        lastUpdatedTime: DateTime.now(),
      );
    } catch (_) {}
  }

  Future<void> load() async {
    try {
      final settings = await repository.getSettings();
      final todayLogs = await repository.getTodayLogs();
      final bgPath = await repository.getBackgroundImagePath();

      int remaining = settings.remainingSeconds;
      int elapsed = settings.sessionElapsedSeconds;
      var status = PomodoroStatus.values.firstWhere(
        (e) => e.name == settings.status,
        orElse: () => PomodoroStatus.idle,
      );
      final mode = PomodoroMode.values.firstWhere(
        (e) => e.name == settings.mode,
        orElse: () => PomodoroMode.work,
      );

      // If running when app closed/backgrounded, calculate elapsed time delta
      if (status == PomodoroStatus.running && settings.lastUpdatedTime != null) {
        final delta = DateTime.now().difference(settings.lastUpdatedTime!).inSeconds;
        if (delta > 0) {
          remaining -= delta;
          elapsed += delta;
        }
      }

      final totalSec = _getDurationForModeStatic(mode, settings) * 60;
      if (remaining <= 0) {
        remaining = totalSec;
        status = PomodoroStatus.idle;
      }

      emit(
        state.copyWith(
          workDurationMinutes: settings.workDurationMinutes,
          shortBreakMinutes: settings.shortBreakMinutes,
          longBreakMinutes: settings.longBreakMinutes,
          sessionsBeforeLongBreak: settings.sessionsBeforeLongBreak,
          completedCycles: todayLogs.length,
          remainingSeconds: remaining,
          totalSeconds: totalSec,
          todayLogs: todayLogs,
          backgroundImagePath: bgPath,
          sessionElapsedSeconds: elapsed,
          isSessionActive: settings.isSessionActive,
          mode: mode,
          status: status,
        ),
      );

      if (status == PomodoroStatus.running) {
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          _onTick();
        });
      }
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  int _getDurationForModeStatic(PomodoroMode mode, PomodoroSetting settings) {
    switch (mode) {
      case PomodoroMode.work:
        return settings.workDurationMinutes;
      case PomodoroMode.shortBreak:
        return settings.shortBreakMinutes;
      case PomodoroMode.longBreak:
        return settings.longBreakMinutes;
    }
  }

  Future<void> start() async {
    if (state.status == PomodoroStatus.running) return;

    _timer?.cancel();
    emit(state.copyWith(status: PomodoroStatus.running, isSessionActive: true));
    await _persistState();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _onTick();
    });
  }

  Future<void> pause() async {
    _timer?.cancel();
    emit(state.copyWith(status: PomodoroStatus.paused));
    await _persistState();
  }

  Future<void> reset() async {
    _timer?.cancel();
    final totalSec = _getDurationForMode(state.mode) * 60;
    emit(
      state.copyWith(
        status: PomodoroStatus.idle,
        remainingSeconds: totalSec,
        totalSeconds: totalSec,
        isSessionActive: false,
        sessionElapsedSeconds: 0,
      ),
    );
    await _persistState();
  }

  Future<void> skip() async {
    _timer?.cancel();
    _advanceToNextMode(wasWorkCompleted: false);
    await _persistState();
  }

  Future<void> _onTick() async {
    final newElapsed = state.isSessionActive
        ? state.sessionElapsedSeconds + 1
        : state.sessionElapsedSeconds;

    if (state.remainingSeconds > 1) {
      emit(
        state.copyWith(
          remainingSeconds: state.remainingSeconds - 1,
          sessionElapsedSeconds: newElapsed,
        ),
      );
      await _persistState();
    } else {
      _timer?.cancel();
      await _onPhaseFinished();
    }
  }

  Future<void> _onPhaseFinished() async {
    if (state.mode == PomodoroMode.work) {
      final completedDuration = state.workDurationMinutes;
      await repository.logCompletedSession(
        completedAt: DateTime.now(),
        durationMinutes: completedDuration,
      );

      final todayLogs = await repository.getTodayLogs();
      final nextCycles = todayLogs.length;
      final isLastSession = nextCycles >= state.sessionsBeforeLongBreak;

      emit(
        state.copyWith(
          completedCycles: nextCycles,
          todayLogs: todayLogs,
          isSessionActive: !isLastSession,
          sessionElapsedSeconds: isLastSession ? 0 : state.sessionElapsedSeconds,
        ),
      );

      _advanceToNextMode(wasWorkCompleted: true);
    } else {
      _advanceToNextMode(wasWorkCompleted: false);
    }
    await _persistState();
  }

  void _advanceToNextMode({required bool wasWorkCompleted}) {
    PomodoroMode nextMode;

    if (state.mode == PomodoroMode.work) {
      if (state.completedCycles > 0 &&
          state.completedCycles % state.sessionsBeforeLongBreak == 0) {
        nextMode = PomodoroMode.longBreak;
      } else {
        nextMode = PomodoroMode.shortBreak;
      }
    } else {
      nextMode = PomodoroMode.work;
    }

    final totalSec = _getDurationForMode(nextMode) * 60;

    emit(
      state.copyWith(
        mode: nextMode,
        status: PomodoroStatus.idle,
        remainingSeconds: totalSec,
        totalSeconds: totalSec,
      ),
    );
  }

  int _getDurationForMode(PomodoroMode mode) {
    switch (mode) {
      case PomodoroMode.work:
        return state.workDurationMinutes;
      case PomodoroMode.shortBreak:
        return state.shortBreakMinutes;
      case PomodoroMode.longBreak:
        return state.longBreakMinutes;
    }
  }

  Future<void> updateSettings({
    required int workDurationMinutes,
    required int shortBreakMinutes,
    required int longBreakMinutes,
    required int sessionsBeforeLongBreak,
  }) async {
    final newWork = workDurationMinutes;
    final newShort = shortBreakMinutes;
    final newLong = longBreakMinutes;
    final newSessions = sessionsBeforeLongBreak;

    int modeDurationMinutes;
    switch (state.mode) {
      case PomodoroMode.work:
        modeDurationMinutes = newWork;
        break;
      case PomodoroMode.shortBreak:
        modeDurationMinutes = newShort;
        break;
      case PomodoroMode.longBreak:
        modeDurationMinutes = newLong;
        break;
    }

    final newTotalSec = modeDurationMinutes * 60;

    if (state.status == PomodoroStatus.idle) {
      emit(
        state.copyWith(
          workDurationMinutes: newWork,
          shortBreakMinutes: newShort,
          longBreakMinutes: newLong,
          sessionsBeforeLongBreak: newSessions,
          remainingSeconds: newTotalSec,
          totalSeconds: newTotalSec,
        ),
      );
    } else {
      final clampedRemaining = state.remainingSeconds.clamp(0, newTotalSec);
      emit(
        state.copyWith(
          workDurationMinutes: newWork,
          shortBreakMinutes: newShort,
          longBreakMinutes: newLong,
          sessionsBeforeLongBreak: newSessions,
          totalSeconds: newTotalSec,
          remainingSeconds: clampedRemaining,
        ),
      );
    }

    try {
      await repository.saveSettings(
        workDurationMinutes: workDurationMinutes,
        shortBreakMinutes: shortBreakMinutes,
        longBreakMinutes: longBreakMinutes,
        sessionsBeforeLongBreak: sessionsBeforeLongBreak,
      );
      await _persistState();
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> setBackgroundImage(String path) async {
    try {
      final savedPath = await repository.saveBackgroundImage(path);
      emit(state.copyWith(backgroundImagePath: savedPath));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> clearBackgroundImage() async {
    try {
      await repository.clearBackgroundImage();
      emit(state.copyWith(backgroundImagePath: null));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> updateLogDescription(int logId, String description) async {
    try {
      await repository.updateLogDescription(
        logId: logId,
        description: description,
      );

      final todayLogs = await repository.getTodayLogs();
      emit(state.copyWith(todayLogs: todayLogs));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }
}
