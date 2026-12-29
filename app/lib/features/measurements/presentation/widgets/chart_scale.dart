import 'dart:math' as math;
import 'dart:ui';

import 'package:app/core/utils/calendar_month.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/presentation/widgets/chart_axis.dart';
import 'package:equatable/equatable.dart';

class ChartScale {
  ChartScale({
    required this.size,
    required this.days,
    required this.topValue,
    this.bottomValue = 0,
    this.step = 0,
    this.view = ChartZoom.none,
  });

  factory ChartScale.of(
    Size size,
    CalendarMonth month,
    List<MeasurementReading> readings,
    int? targetHigh, {
    int? targetLow,
    MeasurementKind kind = MeasurementKind.glucose,
    ChartZoom view = ChartZoom.none,
  }) {
    final ChartAxis axis = ChartAxis.fit(readings, targetHigh, targetLow, kind);
    return ChartScale(
      size: size,
      days: month.days,
      topValue: axis.top,
      bottomValue: axis.bottom,
      step: axis.step,
      view: view,
    );
  }

  static const double labelWidth = 29;
  static const double chartLeft = 4;
  static const double chartTop = 16;
  static const double bottomPad = 24;

  final Size size;
  final int days;
  final double topValue;

  final double step;

  final double bottomValue;

  final ChartZoom view;

  static double plotWidth(double width) => width - labelWidth - chartLeft;
}

Map<int, List<MeasurementReading>> readingsByDay(
  List<MeasurementReading> readings,
  CalendarMonth month,
  PatientClock clock,
) {
  final Map<int, List<MeasurementReading>> byDay =
      <int, List<MeasurementReading>>{};
  for (final MeasurementReading reading in readings) {
    final DateTime? moment = reading.measuredAt;
    if (moment == null) continue;
    final int? day = month.numberOf(clock.wallTime(moment));
    if (day == null) continue;
    byDay.putIfAbsent(day, () => <MeasurementReading>[]).add(reading);
  }
  for (final List<MeasurementReading> day in byDay.values) {
    day.sort((a, b) => a.measuredAt!.compareTo(b.measuredAt!));
  }
  return byDay;
}

extension ChartScaleGeometry on ChartScale {
  double get chartBottom => size.height - ChartScale.bottomPad;
  double get right => size.width - ChartScale.labelWidth;
  double get slot => ChartScale.plotWidth(size.width) * view.zoom / days;

  List<int> get labelDays {
    final int every = slot >= 24 ? 1 : (slot >= 13 ? 2 : 7);
    return <int>[for (int day = 1; day <= days; day += every) day];
  }

  double y(num value) =>
      chartBottom -
      ((value.clamp(bottomValue, topValue) - bottomValue) /
              (topValue - bottomValue)) *
          (chartBottom - ChartScale.chartTop);

  List<int> get ticks {
    final double gap = step > 0 ? step : (topValue - bottomValue) / 3;
    return <int>[
      for (double at = bottomValue; at <= topValue + .01; at += gap) at.round(),
    ];
  }

  double x(int day) => right - (day - .5) * slot + view.shift;

  double barWidth(int count) => math.min(9, math.max(2, slot / count - 1));

  double barStep(int count) => math.max(
    math.min(barWidth(count) + 1, math.max(3, slot / count)),
    slot * .6 / count,
  );

  double center(int day, int index, int count) =>
      x(day) - (index - (count - 1) / 2) * barStep(count);
}

class ChartZoom extends Equatable {
  const ChartZoom({this.zoom = 1, this.shift = 0});

  static const ChartZoom none = ChartZoom();

  static const double most = 6;

  static const double step = 1.5;

  final double zoom;
  final double shift;

  // The view never scrolls past day 1 or the month's last day
  ChartZoom moved({
    required double from,
    required double at,
    required double to,
    required double width,
  }) {
    final double next = to.clamp(1, most).toDouble();
    final double shifted = (from + shift) / zoom * next - at;
    return ChartZoom(
      zoom: next,
      shift: shifted.clamp(0, width * (next - 1)).toDouble(),
    );
  }

  ChartZoom zoomedBy(double times, double plot) =>
      moved(from: plot / 2, at: plot / 2, to: zoom * times, width: plot);

  @override
  List<Object?> get props => <Object?>[zoom, shift];
}
