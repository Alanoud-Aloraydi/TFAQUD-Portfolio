import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:app/features/medications/presentation/cubit/medication_schedule_form_data.dart';
import 'package:flutter/material.dart';

ScheduleFormData newScheduleForm({DoseUnit doseUnit = DoseUnit.tablet}) =>
    ScheduleFormData(
      time: const TimeOfDay(hour: 8, minute: 0),
      dose: 1,
      doseUnit: doseUnit,
      weekdays: {1, 2, 3, 4, 5, 6, 7},
    );

ScheduleFormData scheduleFormOf(MedicationSchedule value) {
  final parts = value.time.split(':');
  final bool monthly = value.repeat == ScheduleRepeat.monthly;
  return ScheduleFormData(
    time: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    dose: value.doseValue,
    doseUnit: value.doseUnit,
    repeat: monthly ? ScheduleRepeat.interval : value.repeat,
    weekdays: value.weekdays.isEmpty
        ? <int>{1, 2, 3, 4, 5, 6, 7}
        : value.weekdays.toSet(),
    intervalDays: monthly
        ? ScheduleFormData.monthlyIntervalDays
        : value.intervalDays ?? ScheduleFormData.defaultIntervalDays,
    formerMonthDays: monthly ? value.monthDays : const <int>[],
    instructions: value.instructions,
  );
}
