import 'package:daily/utils/app_theme.dart';
import 'package:flutter/material.dart';

class WeekLifeStickyHeadersPainter extends CustomPainter {
  const WeekLifeStickyHeadersPainter({
    required this.matrix,
    required this.birthDate,
    required this.totalWeeks,
    required this.weeksPerRow,
    required this.cellSize,
    required this.cellGap,
    required this.leftHeaderWidth,
    required this.topHeaderHeight,
    required this.rightHeaderWidth,
    required this.gridPadding,
  });

  final Matrix4 matrix;
  final DateTime birthDate;
  final int totalWeeks;
  final int weeksPerRow;
  final double cellSize;
  final double cellGap;
  final double leftHeaderWidth;
  final double topHeaderHeight;
  final double rightHeaderWidth;
  final double gridPadding;

  String _getMonthLabel(int month) {
    const months = [
      'Янв',
      'Фев',
      'Мар',
      'Апр',
      'Май',
      'Июн',
      'Июл',
      'Авг',
      'Сен',
      'Окт',
      'Ноя',
      'Дек',
    ];
    return months[(month - 1) % 12];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = matrix.getMaxScaleOnAxis();
    final dx = matrix.storage[12];
    final dy = matrix.storage[13];

    final rowCount = (totalWeeks / weeksPerRow).ceil();
    final stride = cellSize + cellGap;

    final gridWidth = weeksPerRow * cellSize + (weeksPerRow - 1) * cellGap;
    final gridHeight = rowCount * cellSize + (rowCount - 1) * cellGap;

    final x0 = leftHeaderWidth + gridPadding;
    final y0 = topHeaderHeight + gridPadding;

    final gridLeft = x0 * scale + dx;
    final gridRight = (x0 + gridWidth) * scale + dx;
    final gridTop = y0 * scale + dy;
    final gridBottom = (y0 + gridHeight) * scale + dy;

    final bgPaint = Paint()
      ..color = const Color(0xEE141414)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = const Color(0xFF2C2C2C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const monthTextStyle = TextStyle(
      color: AppColors.textSecondary,
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );

    const yearTextStyle = TextStyle(
      color: AppColors.textSecondary,
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );

    final weekTextStyle = TextStyle(
      color: AppColors.textSecondary.withValues(alpha: 0.8),
      fontSize: 9,
      fontWeight: FontWeight.w500,
    );

    // 1. Top Month Headers (4 months spaced across 52 columns starting from birthDate)
    final monthCols = [0, 13, 26, 39];
    final monthY = (gridTop - 18.0).clamp(6.0, gridBottom - 18.0);

    for (final col in monthCols) {
      final colDate = birthDate.add(Duration(days: col * 7));
      final label = _getMonthLabel(colDate.month);

      final colCenterX = x0 + col * stride + cellSize / 2;
      final monthX = colCenterX * scale + dx;

      if (monthX >= -30 && monthX <= size.width + 30) {
        final tp = TextPainter(
          text: TextSpan(text: label, style: monthTextStyle),
          textDirection: TextDirection.ltr,
        )..layout();

        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(monthX, monthY + tp.height / 2),
            width: tp.width + 10,
            height: tp.height + 4,
          ),
          const Radius.circular(4),
        );

        canvas.drawRRect(rect, bgPaint);
        canvas.drawRRect(rect, borderPaint);
        tp.paint(canvas, Offset(monthX - tp.width / 2, monthY));
      }
    }

    // 2. Left Year Headers & 3. Right Week Count Headers (every 5 rows)
    final yearX = (gridLeft - leftHeaderWidth + 6.0)
        .clamp(6.0, gridRight - leftHeaderWidth + 6.0);
    final weekX = (gridRight + 6.0)
        .clamp(gridLeft + 6.0, size.width - rightHeaderWidth + 4.0);

    for (var row = 0; row < rowCount; row += 5) {
      final rowCenterY = y0 + row * stride + cellSize / 2;
      final labelY = rowCenterY * scale + dy;

      if (labelY < -20 || labelY > size.height + 20) continue;

      // Left Year Label
      final yearText = '$row л.';
      final yearTp = TextPainter(
        text: TextSpan(text: yearText, style: yearTextStyle),
        textDirection: TextDirection.ltr,
      )..layout();

      final yearRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          yearX - 2,
          labelY - yearTp.height / 2 - 1,
          yearTp.width + 6,
          yearTp.height + 2,
        ),
        const Radius.circular(4),
      );

      if (row != 0) {
        canvas.drawRRect(yearRect, bgPaint);
        canvas.drawRRect(yearRect, borderPaint);
        yearTp.paint(canvas, Offset(yearX, labelY - yearTp.height / 2));
      }

      // Right Week Count Label
      final weekCount = (row + 1) * 52;
      final weekText = '$weekCount';
      final weekTp = TextPainter(
        text: TextSpan(text: weekText, style: weekTextStyle),
        textDirection: TextDirection.ltr,
      )..layout();

      final weekRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          weekX - 2,
          labelY - weekTp.height / 2 - 1,
          weekTp.width + 6,
          weekTp.height + 2,
        ),
        const Radius.circular(4),
      );

      canvas.drawRRect(weekRect, bgPaint);
      canvas.drawRRect(weekRect, borderPaint);
      weekTp.paint(canvas, Offset(weekX, labelY - weekTp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant WeekLifeStickyHeadersPainter oldDelegate) {
    return matrix != oldDelegate.matrix ||
        birthDate != oldDelegate.birthDate ||
        totalWeeks != oldDelegate.totalWeeks;
  }
}
