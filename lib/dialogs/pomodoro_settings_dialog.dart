import 'dart:async';
import 'dart:io';

import 'package:daily/cubits/pomodoro/pomodoro_cubit.dart';
import 'package:daily/cubits/pomodoro/pomodoro_state.dart';
import 'package:daily/utils/app_theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PomodoroSettingsBottomSheet extends StatefulWidget {
  const PomodoroSettingsBottomSheet({
    super.key,
    required this.cubit,
  });

  final PomodoroCubit cubit;

  static Future<void> show(BuildContext context, PomodoroCubit cubit) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PomodoroSettingsBottomSheet(cubit: cubit),
    );
  }

  @override
  State<PomodoroSettingsBottomSheet> createState() =>
      _PomodoroSettingsBottomSheetState();
}

class _PomodoroSettingsBottomSheetState
    extends State<PomodoroSettingsBottomSheet> {
  // Local duplicate variables for smooth feedback without immediate Drift writes
  late int _workDurationMinutes;
  late int _shortBreakMinutes;
  late int _longBreakMinutes;
  late int _sessionsBeforeLongBreak;

  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    final state = widget.cubit.state;
    _workDurationMinutes = _roundTo5(state.workDurationMinutes.toDouble(), min: 5, max: 120);
    _shortBreakMinutes = _roundTo5(state.shortBreakMinutes.toDouble(), min: 5, max: 60);
    _longBreakMinutes = _roundTo5(state.longBreakMinutes.toDouble(), min: 5, max: 120);
    _sessionsBeforeLongBreak = state.sessionsBeforeLongBreak.clamp(2, 6);
  }

  @override
  void dispose() {
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer?.cancel();
      _performSave();
    }
    super.dispose();
  }

  int _roundTo5(double value, {int min = 5, int max = 120}) {
    final rounded = ((value / 5).round() * 5);
    return rounded.clamp(min, max);
  }

  void _scheduleSave() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _performSave();
    });
  }

  void _performSave() {
    widget.cubit.updateSettings(
      workDurationMinutes: _workDurationMinutes,
      shortBreakMinutes: _shortBreakMinutes,
      longBreakMinutes: _longBreakMinutes,
      sessionsBeforeLongBreak: _sessionsBeforeLongBreak,
    );
  }

  Future<void> _pickBackgroundImage() async {
    final result = await FilePicker.pickFiles(type: FileType.image);
    if (result.isNotEmpty) {
      final path = result.single.path;
      if (path != null) {
        await widget.cubit.setBackgroundImage(path);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sliderTheme = SliderTheme.of(context).copyWith(
      trackHeight: 4.0,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.0),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: AppColors.divider.withValues(alpha: 0.5),
      thumbColor: AppColors.primary,
    );

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              const Row(
                children: [
                  Icon(Icons.tune_rounded, color: AppColors.primary),
                  SizedBox(width: 10),
                  Text(
                    'Настройки Помодоро',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 1. Work Duration Slider (5 min steps)
              _buildSettingHeader('Время работы', '$_workDurationMinutes мин'),
              SliderTheme(
                data: sliderTheme,
                child: Slider(
                  value: _workDurationMinutes.toDouble(),
                  min: 5,
                  max: 120,
                  divisions: 23, // (120 - 5) / 5 = 23 steps
                  onChanged: (value) {
                    setState(() {
                      _workDurationMinutes = _roundTo5(value, min: 5, max: 120);
                    });
                    _scheduleSave();
                  },
                ),
              ),
              const SizedBox(height: 12),

              // 2. Short Break Slider (5 min steps)
              _buildSettingHeader('Короткий перерыв', '$_shortBreakMinutes мин'),
              SliderTheme(
                data: sliderTheme,
                child: Slider(
                  value: _shortBreakMinutes.toDouble(),
                  min: 5,
                  max: 60,
                  divisions: 11, // (60 - 5) / 5 = 11 steps
                  onChanged: (value) {
                    setState(() {
                      _shortBreakMinutes = _roundTo5(value, min: 5, max: 60);
                    });
                    _scheduleSave();
                  },
                ),
              ),
              const SizedBox(height: 12),

              // 3. Long Break Slider (5 min steps)
              _buildSettingHeader('Длинный перерыв', '$_longBreakMinutes мин'),
              SliderTheme(
                data: sliderTheme,
                child: Slider(
                  value: _longBreakMinutes.toDouble(),
                  min: 5,
                  max: 120,
                  divisions: 23, // (120 - 5) / 5 = 23 steps
                  onChanged: (value) {
                    setState(() {
                      _longBreakMinutes = _roundTo5(value, min: 5, max: 120);
                    });
                    _scheduleSave();
                  },
                ),
              ),
              const SizedBox(height: 12),

              // 4. Sessions Count Slider (2 to 6)
              _buildSettingHeader(
                'Сессий до длинного перерыва',
                '$_sessionsBeforeLongBreak',
              ),
              SliderTheme(
                data: sliderTheme,
                child: Slider(
                  value: _sessionsBeforeLongBreak.toDouble(),
                  min: 2,
                  max: 6,
                  divisions: 4,
                  onChanged: (value) {
                    setState(() => _sessionsBeforeLongBreak = value.round());
                    _scheduleSave();
                  },
                ),
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 14),

              // 5. Reworked Background Image Settings Card
              BlocBuilder<PomodoroCubit, PomodoroState>(
                bloc: widget.cubit,
                builder: (context, state) {
                  final hasImg = state.hasBackgroundImage &&
                      File(state.backgroundImagePath!).existsSync();

                  return Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.divider.withValues(alpha: 0.5),
                      ),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        // Thumbnail / Placeholder
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 56,
                            height: 56,
                            color: Colors.black38,
                            child: hasImg
                                ? Image.file(
                                    File(state.backgroundImagePath!),
                                    fit: BoxFit.cover,
                                  )
                                : const Center(
                                    child: Icon(
                                      Icons.wallpaper_rounded,
                                      color: AppColors.textSecondary,
                                      size: 26,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Фон экрана',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                hasImg
                                    ? 'Своё изображение'
                                    : 'Стандартный (черный)',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Выбрать фото',
                          onPressed: _pickBackgroundImage,
                          icon: Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary
                          ),
                        ),
                        if (hasImg) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: 'Сбросить фон',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.error,
                            ),
                            onPressed: () => widget.cubit.clearBackgroundImage(),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingHeader(String title, String valueStr) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          valueStr,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

typedef PomodoroSettingsDialog = PomodoroSettingsBottomSheet;
