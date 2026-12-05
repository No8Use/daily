import 'dart:math' as math;

import 'package:flutter/material.dart';

class WeekLifeCalendarPainter extends CustomPainter {
  const WeekLifeCalendarPainter({
    required this.totalWeeks,
    required this.selectedWeekIndex,
    required this.currentWeekIndex,
    required this.trackingStartWeekIndex,
    required this.weeksPerRow,
    required this.cellSize,
    required this.cellGap,
    required this.leftHeaderWidth,
    required this.topHeaderHeight,
    required this.gridPadding,
    required this.weeklyScores,
    required this.isSunday,
    required this.futureColor,
    required this.neutralColor,
    required this.currentColor,
    required this.currentBorderColor,
    required this.selectedBorderColor,
  });

  final int totalWeeks;
  final int? selectedWeekIndex;
  final int currentWeekIndex;
  final int trackingStartWeekIndex;

  final int weeksPerRow;
  final double cellSize;
  final double cellGap;
  final double leftHeaderWidth;
  final double topHeaderHeight;
  final double gridPadding;

  final Map<int, double?> weeklyScores;

  final bool isSunday;

  final Color futureColor;
  final Color neutralColor;
  final Color currentColor;
  final Color currentBorderColor;
  final Color selectedBorderColor;

  Color _getScoreColor(double score) {
    final normalized = score.clamp(0.0, 1.0);

    if (normalized <= 0.5) {
      return Color.lerp(
        Colors.red.shade400,
        Colors.yellow.shade600,
        normalized * 2,
      )!;
    }

    return Color.lerp(
      Colors.yellow.shade600,
      Colors.green.shade500,
      (normalized - 0.5) * 2,
    )!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..isAntiAlias = true;

    final stride = cellSize + cellGap;
    final radius = Radius.circular(
      math.max(1.5, cellSize * 0.2),
    );

    final x0 = leftHeaderWidth + gridPadding;
    final y0 = topHeaderHeight + gridPadding;

    for (var index = 0; index < totalWeeks; index++) {
      final row = index ~/ weeksPerRow;
      final column = index % weeksPerRow;

      final rect = Rect.fromLTWH(
        x0 + column * stride,
        y0 + row * stride,
        cellSize,
        cellSize,
      );

      final isCurrent = index == currentWeekIndex;
      final isSelected = index == selectedWeekIndex;
      final isFuture = index > currentWeekIndex;
      final isBeforeTracking = index < trackingStartWeekIndex;

      if (isCurrent && isSunday) {
        fillPaint.color = currentBorderColor;
      } else if (isCurrent) {
        fillPaint.color = currentColor;
      } else if (isFuture) {
        fillPaint.color = futureColor;
      } else if (isBeforeTracking) {
        fillPaint.color = neutralColor;
      } else {
        final score = weeklyScores[index];

        fillPaint.color = score == null
            ? neutralColor
            : _getScoreColor(score);
      }

      final rrect = RRect.fromRectAndRadius(
        rect,
        radius,
      );

      canvas.drawRRect(rrect, fillPaint);

      if (isCurrent || isSelected) {
        borderPaint.color = isSelected
            ? selectedBorderColor
            : currentBorderColor;

        borderPaint.strokeWidth = isSelected ? 2.2 : 1.5;

        canvas.drawRRect(rrect, borderPaint);
      }
    }
  }

  @override
  bool shouldRepaint(
    covariant WeekLifeCalendarPainter oldDelegate,
  ) {
    return totalWeeks != oldDelegate.totalWeeks ||
        selectedWeekIndex != oldDelegate.selectedWeekIndex ||
        currentWeekIndex != oldDelegate.currentWeekIndex ||
        trackingStartWeekIndex != oldDelegate.trackingStartWeekIndex ||
        leftHeaderWidth != oldDelegate.leftHeaderWidth ||
        topHeaderHeight != oldDelegate.topHeaderHeight ||
        gridPadding != oldDelegate.gridPadding ||
        !identical(weeklyScores, oldDelegate.weeklyScores) ||
        isSunday != oldDelegate.isSunday ||
        futureColor != oldDelegate.futureColor ||
        neutralColor != oldDelegate.neutralColor ||
        currentColor != oldDelegate.currentColor ||
        currentBorderColor != oldDelegate.currentBorderColor ||
        selectedBorderColor != oldDelegate.selectedBorderColor;
  }
}
