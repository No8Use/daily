
import 'package:daily/cubits/life_calendar/life_calendar_cubit.dart';
import 'package:daily/cubits/life_calendar/life_calendar_state.dart';
import 'package:daily/data/models/life_calendar_models.dart';
import 'package:daily/utils/app_theme.dart';
import 'package:daily/widgets/week_life_calendar_widgets/week_progress_row_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WeekDetailsBottomSheet extends StatelessWidget {
  const WeekDetailsBottomSheet({
    super.key,
    required this.weekIndex,
    required this.weekStart,
  });

  final int weekIndex;
  final DateTime weekStart;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  Future<void> _showReviewEditor({
    required BuildContext context,
    required LifeCalendarCubit cubit,
    required WeeklyReviewData? existingReview,
  }) async {
    final controller = TextEditingController(
      text: existingReview?.description ?? '',
    );

    var rating = existingReview?.rating ?? 5;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          var isSaving = false;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text(
                  existingReview == null
                      ? 'Новый отзыв о неделе'
                      : 'Редактирование отзыва',
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Оценка недели: $rating / 10'),
                      Slider(
                        value: rating.toDouble(),
                        min: 1,
                        max: 10,
                        divisions: 9,
                        label: rating.toString(),
                        onChanged: isSaving
                            ? null
                            : (value) {
                          setDialogState(() {
                            rating = value.round();
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: controller,
                        enabled: !isSaving,
                        maxLines: 5,
                        minLines: 3,
                        maxLength: 1000,
                        decoration: const InputDecoration(
                          labelText: 'Описание',
                          hintText: 'Как прошла эта неделя?',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSaving
                        ? null
                        : () {
                      Navigator.of(dialogContext).pop();
                    },
                    child: const Text('Отмена'),
                  ),
                  FilledButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                      setDialogState(() {
                        isSaving = true;
                      });

                      try {
                        await cubit.saveWeeklyReview(
                          weekIndex: weekIndex,
                          rating: rating,
                          description: controller.text.trim(),
                        );

                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop();
                        }
                      } catch (error) {
                        if (!dialogContext.mounted) return;

                        setDialogState(() {
                          isSaving = false;
                        });

                        ScaffoldMessenger.of(dialogContext)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(error.toString()),
                            ),
                          );
                      }
                    },
                    child: isSaving
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                        : const Text('Сохранить'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Material(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: BlocBuilder<LifeCalendarCubit, LifeCalendarState>(
            builder: (context, state) {
              if (state is! LifeCalendarLoaded) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final cubit = context.read<LifeCalendarCubit>();

              final productivity =
                  state.weeklyProductivity[weekIndex] ??
                      WeekProductivity.empty;

              final review = state.weeklyReviews[weekIndex];

              final canAddReview =
              cubit.canAddWeeklyReview(weekIndex);

              final weekEnd = weekStart.add(
                const Duration(days: 6),
              );

              return SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Неделя ${weekIndex + 1}',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${_formatDate(weekStart)} — '
                          '${_formatDate(weekEnd)}',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Продуктивность',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium,
                    ),
                    const SizedBox(height: 16),

                    if (!productivity.hasData)
                      const Text(
                        'За эту неделю пока нет данных '
                            'о привычках и задачах.',
                      )
                    else ...[
                      WeekProgressRowWidget(
                        title: 'Привычки',
                        completed: productivity.completedHabits,
                        total:
                        productivity.totalHabitOpportunities,
                        progress: productivity.habitProgress,
                      ),
                      const SizedBox(height: 18),
                      WeekProgressRowWidget(
                        title: 'Задачи',
                        completed: productivity.completedTasks,
                        total: productivity.totalTasks,
                        progress: productivity.taskProgress,
                      ),
                      const SizedBox(height: 18),
                      WeekProgressRowWidget(
                        title: 'Общий результат',
                        completed: productivity.completedHabits +
                            productivity.completedTasks,
                        total:
                        productivity.totalHabitOpportunities +
                            productivity.totalTasks,
                        progress: productivity.overallProgress,
                      ),
                    ],

                    const SizedBox(height: 28),
                    const Divider(),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Отзыв о неделе',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium,
                          ),
                        ),
                        if (review != null)
                          Text(
                            '${review.rating}/10',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (review != null) ...[
                      Text(
                        review.description.trim().isEmpty
                            ? 'Описание отсутствует.'
                            : review.description,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium,
                      ),
                      const SizedBox(height: 16),
                    ] else
                      Text(
                        canAddReview
                            ? 'Ты можешь добавить отзыв об этой неделе.'
                            : 'Отзыв можно добавить после завершения недели.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),

                    if (canAddReview)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            _showReviewEditor(
                              context: context,
                              cubit: cubit,
                              existingReview: review,
                            );
                          },
                          icon: Icon(
                            review == null
                                ? Icons.add
                                : Icons.edit,
                          ),
                          label: Text(
                            review == null
                                ? 'Добавить отзыв'
                                : 'Изменить отзыв',
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}