import 'dart:io';

import 'package:daily/cubits/pomodoro/pomodoro_cubit.dart';
import 'package:daily/cubits/pomodoro/pomodoro_state.dart';
import 'package:daily/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PomodoroCubit, PomodoroState>(
      builder: (context, state) {
        final cubit = context.read<PomodoroCubit>();
        final modeColor = _getModeColor(state.mode);

        final hasBgImage = state.hasBackgroundImage &&
            File(state.backgroundImagePath!).existsSync();

        final isRunning = state.status == PomodoroStatus.running;

        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              // 1. Background image (if set)
              if (hasBgImage)
                Positioned.fill(
                  child: Image.file(
                    File(state.backgroundImagePath!),
                    fit: BoxFit.cover,
                  ),
                ),

              // 2. Translucent dark overlay (Lighter black mask)
              Positioned.fill(
                child: Container(
                  color: hasBgImage
                      ? Colors.black.withValues(alpha: 0.40)
                      : const Color(0xFF09090C),
                ),
              ),

              // 3. Screen content - Centered vertically & horizontally
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 32,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Micro session timer & completed sessions count badge
                          if (state.isSessionActive || state.completedCycles > 0)
                            Container(
                              margin: const EdgeInsets.only(bottom: 24),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E1E28)
                                    .withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: modeColor.withValues(alpha: 0.3),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Micro circle with total completed work sessions count
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: modeColor.withValues(alpha: 0.25),
                                      border: Border.all(
                                        color: modeColor.withValues(alpha: 0.5),
                                        width: 1,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${state.completedCycles}',
                                        style: TextStyle(
                                          color: modeColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  // Micro timer elapsed formatted
                                  Text(
                                    state.sessionElapsedFormatted,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Circular Progress & Main Timer
                          // When running (isRunning == true), background, border, shadows, play icon, and subtitle fade to 0.0 opacity,
                          // leaving only the timer text and CircularProgressIndicator visible.
                          GestureDetector(
                            onTap: () {
                              if (isRunning) {
                                cubit.pause();
                              } else {
                                cubit.start();
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: 250,
                              height: 250,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF14141B)
                                    .withValues(alpha: isRunning ? 0.0 : 0.45),
                                border: Border.all(
                                  color: isRunning
                                      ? Colors.transparent
                                      : modeColor.withValues(alpha: 0.25),
                                  width: 2,
                                ),
                                boxShadow: isRunning
                                    ? []
                                    : [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.6),
                                          blurRadius: 24,
                                          offset: const Offset(0, 10),
                                        ),
                                        BoxShadow(
                                          color: modeColor.withValues(
                                            alpha: 0.1,
                                          ),
                                          blurRadius: 16,
                                          spreadRadius: -2,
                                        ),
                                      ],
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 226,
                                    height: 226,
                                    child: CircularProgressIndicator(
                                      value: state.progress,
                                      strokeWidth: 9,
                                      backgroundColor:
                                          modeColor.withValues(alpha: 0.12),
                                      color: modeColor,
                                      strokeCap: StrokeCap.round,
                                    ),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedOpacity(
                                        duration: const Duration(milliseconds: 250),
                                        opacity: isRunning ? 0.0 : 1.0,
                                        child: Icon(
                                          isRunning
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          size: 32,
                                          color:
                                              modeColor.withValues(alpha: 0.85),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        state.remainingFormatted,
                                        style: const TextStyle(
                                          fontSize: 48,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                          fontFeatures: [
                                            FontFeature.tabularFigures()
                                          ],
                                          shadows: [
                                            Shadow(
                                              color: Colors.black87,
                                              blurRadius: 10,
                                              offset: Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      AnimatedOpacity(
                                        duration: const Duration(milliseconds: 250),
                                        opacity: isRunning ? 0.0 : 1.0,
                                        child: Text(
                                          state.mode == PomodoroMode.work
                                              ? 'Сессия ${(state.completedCycles % state.sessionsBeforeLongBreak) + 1} из ${state.sessionsBeforeLongBreak}'
                                              : 'Перерыв',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.7),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 40),

                          // Focus Mode: Hide Reset & Skip buttons when running (0.0 opacity)
                          // Fade back in when paused/idle (1.0 opacity)
                          AnimatedOpacity(
                            duration: const Duration(milliseconds: 300),
                            opacity: isRunning ? 0.0 : 1.0,
                            child: IgnorePointer(
                              ignoring: isRunning,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _Tactile3DButton(
                                    icon: Icons.refresh_rounded,
                                    label: 'Сбросить',
                                    onPressed: cubit.reset,
                                    size: 58,
                                    iconSize: 24,
                                  ),
                                  const SizedBox(width: 44),
                                  _Tactile3DButton(
                                    icon: Icons.skip_next_rounded,
                                    label: 'Пропустить',
                                    onPressed: cubit.skip,
                                    size: 58,
                                    iconSize: 24,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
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
}

class _Tactile3DButton extends StatelessWidget {
  const _Tactile3DButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = 58.0,
    this.iconSize = 24.0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: label,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF1E1E28).withValues(alpha: 0.65),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: iconSize,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
