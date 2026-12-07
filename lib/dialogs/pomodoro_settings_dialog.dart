import 'package:daily/cubits/pomodoro/pomodoro_cubit.dart';
import 'package:daily/utils/app_theme.dart';
import 'package:flutter/material.dart';

class PomodoroSettingsDialog extends StatefulWidget {
  const PomodoroSettingsDialog({
    super.key,
    required this.cubit,
  });

  final PomodoroCubit cubit;

  static Future<void> show(BuildContext context, PomodoroCubit cubit) {
    return showDialog<void>(
      context: context,
      builder: (_) => PomodoroSettingsDialog(cubit: cubit),
    );
  }

  @override
  State<PomodoroSettingsDialog> createState() =>
      _PomodoroSettingsDialogState();
}

class _PomodoroSettingsDialogState extends State<PomodoroSettingsDialog> {
  late final TextEditingController _workController;
  late final TextEditingController _shortBreakController;
  late final TextEditingController _longBreakController;
  late final TextEditingController _sessionsController;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final state = widget.cubit.state;
    _workController = TextEditingController(
      text: state.workDurationMinutes.toString(),
    );
    _shortBreakController = TextEditingController(
      text: state.shortBreakMinutes.toString(),
    );
    _longBreakController = TextEditingController(
      text: state.longBreakMinutes.toString(),
    );
    _sessionsController = TextEditingController(
      text: state.sessionsBeforeLongBreak.toString(),
    );
  }

  @override
  void dispose() {
    _workController.dispose();
    _shortBreakController.dispose();
    _longBreakController.dispose();
    _sessionsController.dispose();
    super.dispose();
  }

  void _save() {
    final work = int.tryParse(_workController.text.trim());
    final shortB = int.tryParse(_shortBreakController.text.trim());
    final longB = int.tryParse(_longBreakController.text.trim());
    final sessions = int.tryParse(_sessionsController.text.trim());

    if (work == null || work < 1 || work > 180) {
      setState(() {
        _errorMessage = 'Укажите время работы от 1 до 180 минут.';
      });
      return;
    }

    if (shortB == null || shortB < 1 || shortB > 60) {
      setState(() {
        _errorMessage = 'Укажите время короткого перерыва от 1 до 60 минут.';
      });
      return;
    }

    if (longB == null || longB < 1 || longB > 120) {
      setState(() {
        _errorMessage = 'Укажите время длинного перерыва от 1 до 120 минут.';
      });
      return;
    }

    if (sessions == null || sessions < 1 || sessions > 20) {
      setState(() {
        _errorMessage = 'Укажите количество сессий от 1 до 20.';
      });
      return;
    }

    Navigator.of(context).pop();

    widget.cubit.updateSettings(
      workDurationMinutes: work,
      shortBreakMinutes: shortB,
      longBreakMinutes: longB,
      sessionsBeforeLongBreak: sessions,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cardBackground,
      title: const Row(
        children: [
          Icon(Icons.tune_rounded, color: AppColors.primary),
          SizedBox(width: 10),
          Text('Настройки Помодоро'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _workController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Время работы (мин)',
                prefixIcon: Icon(Icons.work_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _shortBreakController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Короткий перерыв (мин)',
                prefixIcon: Icon(Icons.coffee_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _longBreakController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Длинный перерыв (мин)',
                prefixIcon: Icon(Icons.free_breakfast_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sessionsController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Сессий до длинного перерыва',
                prefixIcon: Icon(Icons.repeat_rounded),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
