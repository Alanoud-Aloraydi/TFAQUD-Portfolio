import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/calendar_month.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/measurements/domain/entities/chart_target.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/presentation/widgets/chart_legend.dart';
import 'package:app/features/measurements/presentation/widgets/chart_scale.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_reading_tile.dart';
import 'package:flutter/material.dart';

class MeasurementChart extends StatefulWidget {
  const MeasurementChart({
    super.key,
    required this.kind,
    required this.readings,
    required this.month,
    required this.circleId,
    this.target = const ChartTarget(<ChartBand>[]),
  });

  final MeasurementKind kind;
  final List<MeasurementReading> readings;
  final CalendarMonth month;
  final String circleId;

  final ChartTarget target;

  @override
  State<MeasurementChart> createState() => _MeasurementChartState();
}

class _MeasurementChartState extends State<MeasurementChart> {
  static const double _height = 176;

  MeasurementReading? _selected;
  ChartZoom _view = ChartZoom.none;

  @override
  void didUpdateWidget(MeasurementChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month != widget.month) _view = ChartZoom.none;
    if (_selected != null &&
        !widget.readings.any((item) => item.id == _selected!.id)) {
      _selected = null;
    }
  }

  void _select(Offset at, double width) {
    final MeasurementReading? reading = chartReadingTapped(
      at,
      chart: widget,
      size: Size(width, _height),
      view: _view,
      clock: PatientClockScope.of(context),
    );
    setState(() => _selected = reading);
  }

  void _zoom(double width, double times) {
    final ChartZoom next = _view.zoomedBy(times, ChartScale.plotWidth(width));
    setState(() => _view = next);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ChartGestures(
          view: _view,
          width: constraints.maxWidth,
          onView: (view) => setState(() => _view = view),
          onTap: (at) => _select(at, constraints.maxWidth),
          child: MeasurementChartCanvas(
            chart: widget,
            view: _view,
            height: _height,
          ),
        ),
        if (_selected case final reading?) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          MeasurementReadingTile(reading: reading, circleId: widget.circleId),
        ],
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(child: ChartLegend(target: widget.target)),
            ChartZoomButtons(
              zoom: _view.zoom,
              onZoom: (times) => _zoom(constraints.maxWidth, times),
            ),
          ],
        ),
      ],
    ),
  );
}
