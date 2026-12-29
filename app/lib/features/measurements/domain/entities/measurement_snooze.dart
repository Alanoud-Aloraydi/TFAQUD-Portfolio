import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/snoozes/domain/entities/snooze_limit.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';

extension MeasurementSnoozable on MeasurementOccurrence {
  SnoozableTask snoozable(String circleId) => SnoozableTask(
    circleId: circleId,
    key: measurementSnoozeKey(circleId, this),
    task: SnoozedTask.measurement,
    subject: kind.name,
  );

  Duration snoozeRoom(PatientClock clock, DateTime now) => snoozeLimit(
    now: now,
    dose: clock.momentOf(scheduledOn, time),
    nextDose: nextAt,
  );
}
