import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/snoozes/domain/entities/snooze_limit.dart';

extension DoseSnoozable on DoseOccurrence {
  SnoozableTask snoozable(String circleId) => SnoozableTask(
    circleId: circleId,
    key: doseSnoozeKey(circleId, this),
    task: SnoozedTask.dose,
    subject: name,
  );
}

DateTime? nextDoseOf(
  DoseOccurrence dose,
  Iterable<DoseOccurrence> doses,
  PatientClock clock,
) {
  final DateTime at = clock.momentOf(dose.scheduledOn, dose.time);
  DateTime? next;
  for (final DoseOccurrence other in doses) {
    if (other.planId != dose.planId) continue;
    final DateTime moment = clock.momentOf(other.scheduledOn, other.time);
    if (!moment.isAfter(at)) continue;
    if (next == null || moment.isBefore(next)) next = moment;
  }
  return next;
}

Duration doseSnoozeLimit(
  DoseOccurrence dose,
  Iterable<DoseOccurrence> doses,
  PatientClock clock,
  DateTime now,
) => snoozeLimit(
  now: now,
  dose: clock.momentOf(dose.scheduledOn, dose.time),
  nextDose: nextDoseOf(dose, doses, clock),
);
