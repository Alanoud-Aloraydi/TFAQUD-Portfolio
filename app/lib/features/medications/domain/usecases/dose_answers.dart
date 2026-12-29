import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/errors/data_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';

class DoseAnswers {
  const DoseAnswers();

  // Null when the time is still ahead since a dose cannot be taken then
  DoseRecordDraft? taken(DateTime? takenAt, DateTime now) =>
      takenAt != null && takenAt.isAfter(now)
      ? null
      : DoseRecordDraft(outcome: DoseOutcome.taken, takenAt: takenAt ?? now);

  List<DoseOccurrence> withSaved(
    List<DoseOccurrence> occurrences,
    DoseOccurrence answered,
    DoseRecord saved,
  ) => <DoseOccurrence>[
    for (final item in occurrences)
      if (item.scheduleId == answered.scheduleId &&
          item.scheduledOn == answered.scheduledOn)
        item.withRecord(saved)
      else
        item,
  ];

  bool isStale(Failure failure) =>
      failure is ConflictFailure || failure is NotFoundFailure;

  String? refusalKey(Failure failure) =>
      failure is NotFoundFailure ? 'medications.dose_gone' : failure.messageKey;
}
