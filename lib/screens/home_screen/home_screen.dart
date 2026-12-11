import 'package:daily/cubits/habits/habits_cubit.dart';
import 'package:daily/cubits/heatmap/heatmap_cubit.dart';
import 'package:daily/cubits/life_calendar/life_calendar_cubit.dart';
import 'package:daily/cubits/life_calendar/life_calendar_state.dart';
import 'package:daily/cubits/notes/notes_cubit.dart';
import 'package:daily/cubits/pomodoro/pomodoro_cubit.dart';
import 'package:daily/cubits/reviews/reviews_cubit.dart';
import 'package:daily/cubits/tasks/tasks_cubit.dart';
import 'package:daily/data/data_utils/life_calendar_calculator.dart';
import 'package:daily/dialogs/import_mode_dialog.dart';
import 'package:daily/widgets/pomodoro_settings_bottom_sheet.dart';
import 'package:daily/screens/home_screen/nav_bar_item.dart';
import 'package:daily/screens/pomodoro_screen/pomodoro_screen.dart';
import 'package:daily/screens/summary_screen/summary_screen.dart';
import 'package:daily/screens/week_life_calendar/week_life_calendar_screen.dart';
import 'package:daily/utils/app_theme.dart';
import 'package:daily/utils/backup_service.dart';
import 'package:daily/utils/backup_service.dart' as utils;
import 'package:daily/utils/date_utils.dart';
import 'package:daily/utils/service_locator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HeatmapCubit _heatmapCubit;
  late final TasksCubit _tasksCubit;
  late final HabitsCubit _habitsCubit;
  late final NotesCubit _notesCubit;
  late final ReviewsCubit _reviewsCubit;
  late final LifeCalendarCubit _lifeCalendarCubit;
  late final PomodoroCubit _pomodoroCubit;

  int _selectedPage = 0;

  @override
  void initState() {
    super.initState();

    _heatmapCubit = getIt<HeatmapCubit>()..loadHeatmapData();

    _tasksCubit = getIt<TasksCubit>()
      ..loadTasksForDate(AppDateUtils.today);

    _habitsCubit = getIt<HabitsCubit>()..loadHabits();

    _notesCubit = getIt<NotesCubit>()..loadNotes();

    _reviewsCubit = getIt<ReviewsCubit>()
      ..loadReviewForDate(AppDateUtils.today);

    _lifeCalendarCubit = getIt<LifeCalendarCubit>()..load();

    _pomodoroCubit = getIt<PomodoroCubit>()..load();
  }

  @override
  void dispose() {
    _heatmapCubit.close();
    _tasksCubit.close();
    _habitsCubit.close();
    _notesCubit.close();
    _reviewsCubit.close();
    _lifeCalendarCubit.close();

    super.dispose();
  }

  void _reloadAllCubits() {
    _heatmapCubit.loadHeatmapData();
    _tasksCubit.loadTasksForDate(AppDateUtils.today);
    _habitsCubit.loadHabits();
    _notesCubit.loadNotes();
    _reviewsCubit.loadReviewForDate(AppDateUtils.today);
    _lifeCalendarCubit.load();
    _pomodoroCubit.load();
  }

  Future<void> _handleExport() async {
    try {
      await getIt<BackupService>().exportData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка экспорта: $e')),
        );
      }
    }
  }

  Future<void> _handleImport() async {
    try {
      final backupData = await getIt<BackupService>().pickBackupFile();
      if (backupData == null) return;

      if (!mounted) return;

      final mode = await ImportModeDialog.show(context);

      if (mode != null && mounted) {
        await getIt<BackupService>().importData(
          backupData,
          mode == DataImportMode.merge
              ? utils.ImportMode.merge
              : utils.ImportMode.replace,
        );
        if (mounted) {
          _reloadAllCubits();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Данные успешно импортированы!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка импорта: $e')),
        );
      }
    }
  }

  String get _title {
    switch (_selectedPage) {
      case 0:
        return 'Life Calendar';
      case 1:
        return 'Daily';
      case 2:
        return 'Pomodoro';
      default:
        return 'Daily';
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _heatmapCubit),
        BlocProvider.value(value: _tasksCubit),
        BlocProvider.value(value: _habitsCubit),
        BlocProvider.value(value: _notesCubit),
        BlocProvider.value(value: _reviewsCubit),
        BlocProvider.value(value: _lifeCalendarCubit),
        BlocProvider.value(value: _pomodoroCubit),
      ],
      child: Scaffold(
        extendBody: true,
        appBar: AppBar(
          title: Text(
            _title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 23,
            ),
          ),
          actions: [
            if (_selectedPage == 0)
              IconButton(
                tooltip: 'Настройки календаря',
                icon: const Icon(
                  Icons.tune_rounded,
                  color: AppColors.primary,
                ),
                onPressed: _showTargetAgeDialog,
              ),
            if (_selectedPage == 1) ...[
              IconButton(
                tooltip: 'Экспорт данных',
                icon: const Icon(
                  Icons.upload_rounded,
                  color: AppColors.primary,
                ),
                onPressed: _handleExport,
              ),
              IconButton(
                tooltip: 'Импорт данных',
                icon: const Icon(
                  Icons.download_rounded,
                  color: AppColors.primary,
                ),
                onPressed: _handleImport,
              ),
            ],
            if (_selectedPage == 2)
              IconButton(
                tooltip: 'Настройки Помодоро',
                icon: const Icon(
                  Icons.tune_rounded,
                  color: AppColors.primary,
                ),
                onPressed: () =>
                    PomodoroSettingsBottomSheet.show(context, _pomodoroCubit),
              ),
          ],
        ),
        body: IndexedStack(
          index: _selectedPage,
          children: const [
            WeekLifeCalendarScreen(),
            SummaryScreen(),
            PomodoroScreen(),
          ],
        ),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Material(
            elevation: 8,
            shadowColor: Colors.black.withValues(alpha: 0.5),
            color: AppColors.cardBackground.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(24),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.divider.withValues(alpha: 0.6),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  NavBarItem(
                    icon: Icons.calendar_view_week_outlined,
                    selectedIcon: Icons.calendar_view_week_rounded,
                    label: 'Календарь',
                    isSelected: _selectedPage == 0,
                    onTap: () => setState(() => _selectedPage = 0),
                  ),
                  NavBarItem(
                    icon: Icons.dashboard_outlined,
                    selectedIcon: Icons.dashboard_rounded,
                    label: 'Задачи|Привычки',
                    isSelected: _selectedPage == 1,
                    onTap: () => setState(() => _selectedPage = 1),
                  ),
                  NavBarItem(
                    icon: Icons.timer_outlined,
                    selectedIcon: Icons.timer_rounded,
                    label: 'Помодоро',
                    isSelected: _selectedPage == 2,
                    onTap: () => setState(() => _selectedPage = 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showTargetAgeDialog() async {
    final cubit = _lifeCalendarCubit;
    final state = cubit.state;
    if (state is! LifeCalendarLoaded) return;

    final currentAge = LifeCalendarCalculator().calculateAge(
      birthDate: state.settings.birthDate,
      date: AppDateUtils.today,
    );

    final newTargetAge = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return _TargetAgeDialog(
          initialAge: state.settings.targetAge,
          currentAge: currentAge,
        );
      },
    );

    if (newTargetAge != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        cubit.updateTargetAge(newTargetAge);
      });
    }
  }
}

class _TargetAgeDialog extends StatefulWidget {
  final int initialAge;
  final int currentAge;

  const _TargetAgeDialog({
    required this.initialAge,
    required this.currentAge,
  });

  @override
  State<_TargetAgeDialog> createState() => _TargetAgeDialogState();
}

class _TargetAgeDialogState extends State<_TargetAgeDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialAge.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Настройки календаря'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Возраст отображения',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () {
            final age = int.tryParse(_controller.text);
            if (age == null || age <= widget.currentAge || age > 120) {
              return;
            }
            Navigator.pop(context, age);
          },
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
