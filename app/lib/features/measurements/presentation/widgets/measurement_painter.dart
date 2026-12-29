import 'package:app/core/utils/calendar_month.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/measurements/domain/entities/chart_target.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/measurements/presentation/widgets/chart_axis.dart';
import 'package:app/features/measurements/presentation/widgets/chart_readings.dart';
import 'package:app/features/measurements/presentation/widgets/chart_scale.dart';
import 'package:flutter/material.dart';

// The axis holds the range the readings live in never down to zero
class MeasurementPainter extends CustomPainter {
  MeasurementPainter(
    this.kind,
    this.readings,
    this.month,
    this.target,
    this.clock, {
    this.view = ChartZoom.none,
  });

  final MeasurementKind kind;
  final List<MeasurementReading> readings;
  final CalendarMonth month;
  final ChartTarget target;

  final PatientClock clock;

  final ChartZoom view;

  @override
  void paint(Canvas canvas, Size size) {
    final ChartScale scale = ChartScale.of(
      size,
      month,
      readings,
      target.high,
      targetLow: target.low,
      kind: kind,
      view: view,
    );
    paintChartBands(canvas, scale, target);
    paintValueAxis(canvas, scale);
    final Map<int, List<MeasurementReading>> byDay = readingsByDay(
      readings,
      month,
      clock,
    );
    paintChartReadings(canvas, scale, size, kind, byDay);
  }

  @override
  bool shouldRepaint(covariant MeasurementPainter oldDelegate) =>
      oldDelegate.readings != readings ||
      oldDelegate.month != month ||
      oldDelegate.target != target ||
      oldDelegate.clock != clock ||
      oldDelegate.view != view;
}

void paintChartBands(Canvas canvas, ChartScale scale, ChartTarget target) {
  for (final ChartBand band in target.bands) {
    canvas.drawRect(
      Rect.fromLTRB(
        ChartScale.chartLeft,
        scale.y(band.high),
        scale.right,
        scale.y(band.low),
      ),
      Paint()..color = ChartColors.band(band),
    );
  }
}
