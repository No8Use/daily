import 'package:daily/cubits/pomodoro/pomodoro_cubit.dart';
import 'package:daily/cubits/pomodoro/pomodoro_state.dart';
import 'package:daily/data/database/app_database.dart';
import 'package:daily/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class PomodoroScreen extends StatelessWidget {
  const PomodoroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PomodoroCubit, PomodoroState>(
      builder: (context, state) {
        final cubit = context.read<PomodoroCubit>();

        final modeColor = _getModeColor(state.mode);
        final modeTitle = _getModeTitle(state.mode);

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            child: Column(
              children: [
                // Top Mode Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: modeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: modeColor.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getModeIcon(state.mode),
                        size: 18,
                        color: modeColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        modeTitle,
                        style: TextStyle(
                          color: modeColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Circular Progress & Timer Display
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 230,
                        height: 230,
                        child: CircularProgressIndicator(
                          value: state.progress,
                          strokeWidth: 10,
                          backgroundColor: modeColor.withValues(alpha: 0.15),
                          color: modeColor,
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.remainingFormatted,
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            state.mode == PomodoroMode.work
                                ? 'Сессия ${(state.completedCycles % state.sessionsBeforeLongBreak) + 1} из ${state.sessionsBeforeLongBreak}'
                                : 'Перерыв',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 36),

                // Timer Action Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Сбросить',
                      onPressed: cubit.reset,
                      iconSize: 24,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: FloatingActionButton(
                        heroTag: 'pomodoro_play_pause',
                        elevation: 4,
                        backgroundColor: modeColor,
                        foregroundColor: Colors.black,
                        onPressed: () {
                          if (state.status == PomodoroStatus.running) {
                            cubit.pause();
                          } else {
                            cubit.start();
                          }
                        },
                        child: Icon(
                          state.status == PomodoroStatus.running
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 38,
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    IconButton.filledTonal(
                      tooltip: 'Пропустить',
                      onPressed: cubit.skip,
                      iconSize: 24,
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 40),

                // Today's Stats & Completed Sessions List
                Card(
                  color: AppColors.cardBackground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.divider),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.task_alt_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Выполнено сегодня: ${state.todayCompletedCount} сессий',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (state.todayLogs.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 8),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: state.todayLogs.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 12),
                            itemBuilder: (context, index) {
                              final log = state.todayLogs[index];
                              return _PomodoroLogTile(
                                log: log,
                                onEditDescription: () =>
                                    _showLogDescriptionDialog(context, cubit, log),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getModeColor(PomodoroMode mode) {
    switch (mode) {
      case PomodoroMode.work:
        return AppColors.primary;
      case PomodoroMode.shortBreak:
        return AppColors.primaryVariant;
      case PomodoroMode.longBreak:
        return AppColors.secondary;
    }
  }

  String _getModeTitle(PomodoroMode mode) {
    switch (mode) {
      case PomodoroMode.work:
        return 'Рабочая сессия';
      case PomodoroMode.shortBreak:
        return 'Короткий перерыв';
      case PomodoroMode.longBreak:
        return 'Длинный перерыв';
    }
  }

  IconData _getModeIcon(PomodoroMode mode) {
    switch (mode) {
      case PomodoroMode.work:
        return Icons.work_outline;
      case PomodoroMode.shortBreak:
        return Icons.coffee_outlined;
      case PomodoroMode.longBreak:
        return Icons.free_breakfast_outlined;
    }
  }

  Future<void> _showLogDescriptionDialog(
    BuildContext context,
    PomodoroCubit cubit,
    PomodoroLog log,
  ) async {
    final controller = TextEditingController(text: log.description);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: const Text('Что было сделано'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Опишите задачи, выполненные за эту сессию...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result != null) {
      await cubit.updateLogDescription(log.id, result);
    }
  }
}

class _PomodoroLogTile extends StatelessWidget {
  const _PomodoroLogTile({
    required this.log,
    required this.onEditDescription,
  });

  final PomodoroLog log;
  final VoidCallback onEditDescription;

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('HH:mm').format(log.completedAt);
    final hasDesc = log.description.trim().isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          timeStr,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Сессия ${log.durationMinutes} мин',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              if (hasDesc) ...[
                const SizedBox(height: 2),
                Text(
                  log.description,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          iconSize: 18,
          tooltip: hasDesc ? 'Изменить описание' : 'Добавить описание',
          icon: Icon(
            hasDesc ? Icons.edit_note : Icons.add_comment_outlined,
            color: AppColors.primary,
          ),
          onPressed: onEditDescription,
        ),
      ],
    );
  }
}
