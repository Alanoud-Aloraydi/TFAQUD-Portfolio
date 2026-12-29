import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_tasks_loading.dart';
import 'package:equatable/equatable.dart';

class MeasurementReadingsState extends Equatable {
  const MeasurementReadingsState({
    this.status = MeasurementLoadStatus.initial,
    this.readings = const [],
    this.errorKey,
    this.firstDay,
    this.firstDayFailed = false,
  });

  final MeasurementLoadStatus status;
  final List<MeasurementReading> readings;
  final String? errorKey;

  /// The day of the first reading ever and null when there is none
  final DateTime? firstDay;
  final bool firstDayFailed;

  MeasurementReadingsState withReadings(
    MeasurementLoadStatus status,
    List<MeasurementReading> readings, {
    String? errorKey,
  }) => MeasurementReadingsState(
    status: status,
    readings: readings,
    errorKey: errorKey,
    firstDay: firstDay,
    firstDayFailed: firstDayFailed,
  );

  MeasurementReadingsState withFirstDay(DateTime? day, {bool failed = false}) =>
      MeasurementReadingsState(
        status: status,
        readings: readings,
        errorKey: errorKey,
        firstDay: day,
        firstDayFailed: failed,
      );

  @override
  List<Object?> get props => [
    status,
    readings,
    errorKey,
    firstDay,
    firstDayFailed,
  ];
}
