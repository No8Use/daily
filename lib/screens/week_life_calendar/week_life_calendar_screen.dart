import 'dart:math' as math;

import 'package:daily/cubits/life_calendar/life_calendar_cubit.dart';
import 'package:daily/cubits/life_calendar/life_calendar_state.dart';
import 'package:daily/dialogs/life_calendar_setup_dialog.dart';
import 'package:daily/utils/app_theme.dart';
import 'package:daily/utils/date_utils.dart';
import 'package:daily/utils/painters/week_life_calendar_painter.dart';
import 'package:daily/utils/painters/week_life_sticky_headers_painter.dart';
import 'package:daily/utils/service_locator.dart';
import 'package:daily/widgets/week_life_calendar_widgets/week_details_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WeekLifeCalendarScreen extends StatelessWidget {
  const WeekLifeCalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LifeCalendarCubit>()..load(),
      child: const _WeekLifeCalendarView(),
    );
  }
}

const Color _futureWeekColor = Color(0xFF48505C);

class _WeekLifeCalendarView extends StatefulWidget {
  const _WeekLifeCalendarView();

  @override
  State<_WeekLifeCalendarView> createState() =>
      _WeekLifeCalendarViewState();
}

class _WeekLifeCalendarViewState extends State<_WeekLifeCalendarView> {
  static const int _weeksPerRow = 52;

  static const double _cellSize = 12;
  static const double _cellGap = 3;

  static const double _leftHeaderWidth = 32;
  static const double _topHeaderHeight = 22;
  static const double _rightHeaderWidth = 36;
  static const double _gridPadding = 12;

  static const double _maximumScale = 12;

  late final TransformationController _transformationController =
      TransformationController();

  int? _selectedWeekIndex;

  double _fitScale = 1;
  double _minScale = 0.5;
  double _maxScale = _maximumScale;

  bool _initialTransformApplied = false;
  bool _setupDialogVisible = false;
  bool _setupWasRequired = false;

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  void _scheduleSetupDialog() {
    if (_setupDialogVisible) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _setupDialogVisible) return;

      _showSetupDialog();
    });
  }

  Future<void> _showSetupDialog() async {
    if (!mounted || _setupDialogVisible) return;

    _setupDialogVisible = true;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => BlocProvider.value(
          value: context.read<LifeCalendarCubit>(),
          child: const LifeCalendarSetupDialog(),
        ),
      );
    } finally {
      _setupDialogVisible = false;
    }
  }

  Matrix4 _getCenteredMatrix({
    required double scale,
    required Size viewportSize,
    required Size canvasSize,
  }) {
    final dx = (viewportSize.width - canvasSize.width * scale) / 2;
    final dy = (viewportSize.height - canvasSize.height * scale) / 2;
    return Matrix4.identity()
      ..translate(dx, dy)
      ..scale(scale);
  }

  void _applyInitialTransform(
    double fitScale,
    Size viewportSize,
    Size canvasSize,
  ) {
    if (_initialTransformApplied) return;

    _initialTransformApplied = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _transformationController.value = _getCenteredMatrix(
        scale: fitScale,
        viewportSize: viewportSize,
        canvasSize: canvasSize,
      );
    });
  }

  Future<void> _showWeekDetails({
    required int weekIndex,
    required LifeCalendarCubit cubit,
  }) async {
    if (weekIndex < 0) return;

    final currentState = cubit.state;

    if (currentState is! LifeCalendarLoaded) return;

    if (weekIndex > currentState.currentWeekIndex) {
      return;
    }

    final weekStart = cubit.getWeekStart(weekIndex);

    setState(() {
      _selectedWeekIndex = weekIndex;
    });

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return BlocProvider.value(
          value: cubit,
          child: WeekDetailsBottomSheet(
            weekIndex: weekIndex,
            weekStart: weekStart,
          ),
        );
      },
    );

    if (!mounted) return;

    setState(() {
      _selectedWeekIndex = null;
    });
  }

  int? _getWeekIndexAtPosition({
    required Offset position,
    required int totalWeeks,
  }) {
    final x0 = _leftHeaderWidth + _gridPadding;
    final y0 = _topHeaderHeight + _gridPadding;

    final localX = position.dx - x0;
    final localY = position.dy - y0;

    if (localX < 0 || localY < 0) {
      return null;
    }

    final stride = _cellSize + _cellGap;

    final column = (localX / stride).floor();
    final row = (localY / stride).floor();

    if (column < 0 || column >= _weeksPerRow || row < 0) {
      return null;
    }

    final insideCellX = localX - column * stride;
    final insideCellY = localY - row * stride;

    if (insideCellX >= _cellSize || insideCellY >= _cellSize) {
      return null;
    }

    final index = row * _weeksPerRow + column;

    if (index >= totalWeeks) {
      return null;
    }

    return index;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LifeCalendarCubit, LifeCalendarState>(
      listener: (context, state) {
        if (state is LifeCalendarSetupRequired) {
          _setupWasRequired = true;
          _scheduleSetupDialog();
        }

        if (state is LifeCalendarLoaded && _setupWasRequired) {
          _setupWasRequired = false;
          _initialTransformApplied = false;
          _selectedWeekIndex = null;
        }
      },
      builder: (context, state) {
        if (state is LifeCalendarInitial ||
            state is LifeCalendarLoading ||
            state is LifeCalendarSetupRequired) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (state is LifeCalendarError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 36,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      context.read<LifeCalendarCubit>().load();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Повторить'),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is! LifeCalendarLoaded) {
          return const SizedBox.shrink();
        }

        final cubit = context.read<LifeCalendarCubit>();

        final totalWeeks = state.totalWeeks;
        final currentWeekIndex = state.currentWeekIndex;
        final trackingStartWeekIndex = state.trackingStartWeekIndex;

        final rowCount = (totalWeeks / _weeksPerRow).ceil();

        final gridWidth =
            _weeksPerRow * _cellSize + (_weeksPerRow - 1) * _cellGap;
        final gridHeight = rowCount * _cellSize + (rowCount - 1) * _cellGap;

        final canvasWidth =
            _leftHeaderWidth + _gridPadding * 2 + gridWidth + _rightHeaderWidth;
        final canvasHeight =
            _topHeaderHeight + _gridPadding * 2 + gridHeight;

        return LayoutBuilder(
          builder: (context, constraints) {
            final viewportWidth = constraints.maxWidth;
            final viewportHeight = constraints.maxHeight;

            final viewportSize = Size(viewportWidth, viewportHeight);
            final canvasSize = Size(canvasWidth, canvasHeight);

            final fitScale = math
                .min(
                  viewportWidth / canvasWidth,
                  viewportHeight / canvasHeight,
                )
                .clamp(0.01, 1.0)
                .toDouble();

            _fitScale = fitScale;
            _minScale = (fitScale * 0.6).clamp(0.01, 1.0).toDouble();
            _maxScale = math.max(
              _maximumScale,
              fitScale * 20,
            );

            _applyInitialTransform(
              fitScale,
              viewportSize,
              canvasSize,
            );

            return Stack(
              children: [
                // 1. Interactive Grid View
                Positioned.fill(
                  child: InteractiveViewer(
                    transformationController: _transformationController,
                    constrained: false,
                    alignment: Alignment.topLeft,
                    minScale: _minScale,
                    maxScale: _maxScale,
                    boundaryMargin: EdgeInsets.symmetric(
                      horizontal: viewportWidth * 0.8,
                      vertical: viewportHeight * 0.8,
                    ),
                    panEnabled: true,
                    scaleEnabled: true,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: canvasWidth,
                      height: canvasHeight,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) {
                          final index = _getWeekIndexAtPosition(
                            position: details.localPosition,
                            totalWeeks: totalWeeks,
                          );

                          if (index == null || index > currentWeekIndex) {
                            return;
                          }

                          _showWeekDetails(
                            weekIndex: index,
                            cubit: cubit,
                          );
                        },
                        child: CustomPaint(
                          size: Size(
                            canvasWidth,
                            canvasHeight,
                          ),
                          painter: WeekLifeCalendarPainter(
                            totalWeeks: totalWeeks,
                            selectedWeekIndex: _selectedWeekIndex,
                            currentWeekIndex: currentWeekIndex,
                            trackingStartWeekIndex: trackingStartWeekIndex,
                            weeksPerRow: _weeksPerRow,
                            cellSize: _cellSize,
                            cellGap: _cellGap,
                            leftHeaderWidth: _leftHeaderWidth,
                            topHeaderHeight: _topHeaderHeight,
                            gridPadding: _gridPadding,
                            weeklyScores: state.weeklyScores,
                            isSunday: AppDateUtils.today.weekday ==
                                DateTime.sunday,
                            futureColor: _futureWeekColor,
                            neutralColor: Colors.blueGrey
                                .withValues(alpha: 0.35),
                            currentColor: Colors.blueGrey.shade500,
                            currentBorderColor: AppColors.secondary,
                            selectedBorderColor:
                                Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // 2. Sticky Axis Headers Overlay
                Positioned.fill(
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: _transformationController,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: WeekLifeStickyHeadersPainter(
                            matrix: _transformationController.value,
                            totalWeeks: totalWeeks,
                            weeksPerRow: _weeksPerRow,
                            cellSize: _cellSize,
                            cellGap: _cellGap,
                            leftHeaderWidth: _leftHeaderWidth,
                            topHeaderHeight: _topHeaderHeight,
                            rightHeaderWidth: _rightHeaderWidth,
                            gridPadding: _gridPadding,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
