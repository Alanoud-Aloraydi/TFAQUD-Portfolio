import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/features/medications/domain/entities/dose_snooze.dart';
import 'package:app/features/measurements/domain/entities/measurement_snooze.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/entities/dose_retention.dart';
import 'package:equatable/equatable.dart';

class TodayTask extends Equatable {
  const TodayTask._({
    required this.kind,
    required this.day,
    required this.time,
    required this.status,
    this.dose,
    this.measurement,
    this.appointment,
  });

  TodayTask.medication(DoseOccurrence value, TodayTaskStatus status)
    : this._(
        kind: TodayTaskKind.medication,
        day: value.scheduledOn,
        time: value.time,
        status: status,
        dose: value,
      );

  TodayTask.measurement(MeasurementOccurrence value, TodayTaskStatus status)
    : this._(
        kind: TodayTaskKind.measurement,
        day: value.scheduledOn,
        time: value.time,
        status: status,
        measurement: value,
      );

  TodayTask.appointment(CareAppointment value, TodayTaskStatus status)
    : this._(
        kind: TodayTaskKind.appointment,
        day: value.scheduledOn,
        time: value.time,
        status: status,
        appointment: value,
      );

  final TodayTaskKind kind;
  final DateTime day;

  final String time;
  final TodayTaskStatus status;
  final DoseOccurrence? dose;
  final MeasurementOccurrence? measurement;
  final CareAppointment? appointment;

  DateTime get scheduledAt => wallClockAt(day, time);

  TodayTask withStatus(TodayTaskStatus value) => TodayTask._(
    kind: kind,
    day: day,
    time: time,
    status: value,
    dose: dose,
    measurement: measurement,
    appointment: appointment,
  );

  @override
  List<Object?> get props => todayTaskProps(this);
}

enum TodayTaskKind { medication, measurement, appointment }

enum TodayTaskStatus { done, next, late, later }

List<Object?> todayTaskProps(TodayTask task) => <Object?>[
  task.kind,
  task.day,
  task.time,
  task.status,
  task.dose,
  task.measurement,
  task.appointment,
];

TodayTaskStatus todayDoseStatus(DoseOccurrence dose, DateTime wall) {
  if (dose.record != null) return TodayTaskStatus.done;
  return switch (medicationTimingState(dose, wall)) {
    DoseTimingState.late || DoseTimingState.missed => TodayTaskStatus.late,
    _ => TodayTaskStatus.later,
  };
}

TodayTaskStatus todayMeasurementStatus(
  MeasurementOccurrence item,
  DateTime now,
) {
  if (item.record != null) return TodayTaskStatus.done;
  if (now.isAfter(item.deadlineAt)) return TodayTaskStatus.late;
  return TodayTaskStatus.later;
}

TodayTaskStatus todayAppointmentStatus(CareAppointment item, DateTime wall) {
  if (item.status == AppointmentStatus.completed) return TodayTaskStatus.done;
  return item.scheduledAt.isAfter(wall)
      ? TodayTaskStatus.later
      : TodayTaskStatus.late;
}

int todayTaskOrder(TodayTask a, TodayTask b) {
  final int byTime = a.scheduledAt.compareTo(b.scheduledAt);
  return byTime != 0 ? byTime : a.kind.index.compareTo(b.kind.index);
}

bool isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DoseOccurrence? firstDoseOn(List<DoseOccurrence> doses, DateTime tomorrow) {
  final List<DoseOccurrence> tomorrowDoses = <DoseOccurrence>[
    for (final DoseOccurrence dose in doses)
      if (isSameDate(dose.scheduledOn, tomorrow) && dose.record == null) dose,
  ]..sort((a, b) => a.time.compareTo(b.time));
  return tomorrowDoses.firstOrNull;
}

CareAppointment? nextAppointment(
  List<CareAppointment> appointments,
  DateTime wall,
) {
  final List<CareAppointment> coming = <CareAppointment>[
    for (final CareAppointment item in appointments)
      if (item.status == AppointmentStatus.scheduled &&
          item.scheduledAt.isAfter(wall))
        item,
  ]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return coming.firstOrNull;
}

extension TodayTaskSnooze on TodayTask {
  SnoozableTask? snoozable(String circleId) =>
      dose?.snoozable(circleId) ?? measurement?.snoozable(circleId);

  String? snoozeKey(String circleId) => snoozable(circleId)?.key;
}
