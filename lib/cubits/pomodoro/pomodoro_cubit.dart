import 'dart:async';

import 'package:daily/cubits/pomodoro/pomodoro_state.dart';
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

  Future<void> load() async {
    try {
      final settings = await repository.getSettings();
      final todayLogs = await repository.getTodayLogs();
      final bgPath = await repository.getBackgroundImagePath();

      final workSec = settings.workDurationMinutes * 60;

      emit(
        state.copyWith(
          workDurationMinutes: settings.workDurationMinutes,
          shortBreakMinutes: settings.shortBreakMinutes,
          longBreakMinutes: settings.longBreakMinutes,
          sessionsBeforeLongBreak: settings.sessionsBeforeLongBreak,
          remainingSeconds: workSec,
          totalSeconds: workSec,
          todayLogs: todayLogs,
          backgroundImagePath: bgPath,
        ),
      );
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  void start() {
    if (state.status == PomodoroStatus.running) return;

    _timer?.cancel();
    emit(state.copyWith(status: PomodoroStatus.running));

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _onTick();
    });
  }

  void pause() {
    _timer?.cancel();
    emit(state.copyWith(status: PomodoroStatus.paused));
  }

  void reset() {
    _timer?.cancel();
    final totalSec = _getDurationForMode(state.mode) * 60;
    emit(
      state.copyWith(
        status: PomodoroStatus.idle,
        remainingSeconds: totalSec,
        totalSeconds: totalSec,
      ),
    );
  }

  void skip() {
    _timer?.cancel();
    _advanceToNextMode(wasWorkCompleted: false);
  }

  Future<void> _onTick() async {
    if (state.remainingSeconds > 1) {
      emit(state.copyWith(remainingSeconds: state.remainingSeconds - 1));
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
      final nextCycles = state.completedCycles + 1;

      emit(
        state.copyWith(
          completedCycles: nextCycles,
          todayLogs: todayLogs,
        ),
      );

      _advanceToNextMode(wasWorkCompleted: true);
    } else {
      _advanceToNextMode(wasWorkCompleted: false);
    }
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
    try {
      await repository.saveSettings(
        workDurationMinutes: workDurationMinutes,
        shortBreakMinutes: shortBreakMinutes,
        longBreakMinutes: longBreakMinutes,
        sessionsBeforeLongBreak: sessionsBeforeLongBreak,
      );

      final workSec = workDurationMinutes * 60;

      emit(
        state.copyWith(
          workDurationMinutes: workDurationMinutes,
          shortBreakMinutes: shortBreakMinutes,
          longBreakMinutes: longBreakMinutes,
          sessionsBeforeLongBreak: sessionsBeforeLongBreak,
          mode: PomodoroMode.work,
          status: PomodoroStatus.idle,
          remainingSeconds: workSec,
          totalSeconds: workSec,
        ),
      );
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
