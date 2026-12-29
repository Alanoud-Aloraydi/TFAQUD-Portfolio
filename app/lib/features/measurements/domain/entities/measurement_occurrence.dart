import 'package:app/core/utils/schedule_day.dart';
import 'package:app/core/reminders/shared_snooze.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:equatable/equatable.dart';

class MeasurementOccurrence extends Equatable {
  const MeasurementOccurrence({
    required this.planId,
    required this.versionId,
    required this.kind,
    required this.scheduledOn,
    required this.time,
    required this.deadlineAt,
    required this.status,
    this.measurementState,
    this.record,
    this.snooze,
    this.nextAt,
  });

  final String planId;
  final String versionId;
  final MeasurementKind kind;
  final DateTime scheduledOn;
  final String time;
  final DateTime deadlineAt;
  final MeasurementStatus status;

  final String? measurementState;
  final MeasurementReading? record;

  final SharedSnooze? snooze;

  final DateTime? nextAt;

  bool canBeNextTaskAt(DateTime now) {
    if (record != null) return false;
    if (status != MeasurementStatus.upcoming &&
        status != MeasurementStatus.due) {
      return false;
    }
    if (now.isBefore(wallClockAt(scheduledOn, time))) return true;
    if (now.isAfter(deadlineAt)) return false;
    return scheduledOn.year == now.year &&
        scheduledOn.month == now.month &&
        scheduledOn.day == now.day;
  }

  bool supersededAt(DateTime now) => nextAt != null && !now.isBefore(nextAt!);

  MeasurementOccurrence withNextAt(DateTime? value) => MeasurementOccurrence(
    planId: planId,
    versionId: versionId,
    kind: kind,
    scheduledOn: scheduledOn,
    time: time,
    deadlineAt: deadlineAt,
    status: status,
    measurementState: measurementState,
    record: record,
    snooze: snooze,
    nextAt: value,
  );

  @override
  List<Object?> get props => [
    planId,
    versionId,
    kind,
    scheduledOn,
    time,
    deadlineAt,
    status,
    measurementState,
    record,
    snooze,
    nextAt,
  ];
}

String measurementSnoozeKey(String circleId, MeasurementOccurrence task) {
  final DateTime day = task.scheduledOn;
  return '$circleId|measurement|${task.versionId}|${task.time}|'
      '${day.year}-${day.month}-${day.day}';
}
