import 'package:app/core/reminders/shared_snooze.dart';
import 'package:app/core/constants/plan_limits.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:equatable/equatable.dart';

class DoseOccurrence extends Equatable {
  const DoseOccurrence({
    required this.planId,
    required this.scheduleId,
    required this.scheduledOn,
    required this.time,
    required this.name,
    required this.strengthValue,
    required this.strengthUnit,
    required this.dosageForm,
    required this.doseValue,
    required this.doseUnit,
    this.missedAfterMinutes = PlanLimits.defaultMissedAfterMinutes,
    this.timingState,
    this.instructions,
    this.reason,
    this.record,
    this.snooze,
  });

  final String planId;
  final String scheduleId;
  final DateTime scheduledOn;
  final String time;
  final String name;
  final double strengthValue;
  final StrengthUnit strengthUnit;
  final DosageForm dosageForm;
  final double doseValue;
  final DoseUnit doseUnit;
  final int missedAfterMinutes;
  final String? instructions;

  final String? reason;
  final DoseRecord? record;
  final DoseTimingState? timingState;

  final SharedSnooze? snooze;

  bool isHistoryAt(DateTime now) =>
      record != null || !wallClockAt(scheduledOn, time).isAfter(now);

  @override
  List<Object?> get props => [
    planId,
    scheduleId,
    scheduledOn,
    time,
    name,
    strengthValue,
    strengthUnit,
    dosageForm,
    doseValue,
    doseUnit,
    missedAfterMinutes,
    instructions,
    reason,
    record,
    timingState,
    snooze,
  ];
}

enum DoseTimingState { upcoming, due, late, missed }

enum DoseOutcome { taken, skipped }

enum DoseUnit { tablet, capsule, milliliter, drop, puff, unit }

class DoseRecordDraft extends Equatable {
  const DoseRecordDraft({
    required this.outcome,
    this.takenAt,
    this.skipReason,
    this.skipReasonNote,
  });

  final DoseOutcome outcome;
  final DateTime? takenAt;
  final DoseSkipReason? skipReason;
  final String? skipReasonNote;

  @override
  List<Object?> get props => [outcome, takenAt, skipReason, skipReasonNote];
}

extension DoseLateness on DoseOccurrence {
  bool isTakenLate(PatientClock clock) {
    final DateTime? takenAt = record?.takenAt;
    if (record?.outcome != DoseOutcome.taken || takenAt == null) return false;
    final DateTime boundary = clock
        .momentOf(scheduledOn, time)
        .add(Duration(minutes: missedAfterMinutes));
    return !takenAt.toUtc().isBefore(boundary);
  }
}

enum DoseSkipReason {
  forgotten,
  unavailable,
  sideEffects,
  patientRefused,
  other,
}

class DoseRecord extends Equatable {
  const DoseRecord({
    required this.id,
    required this.outcome,
    required this.recordedAt,
    this.takenAt,
    this.skipReason,
    this.skipReasonNote,
    this.recordedByAccountId,
    this.recordedByName,
    this.recordedByAvatarCode,
  });

  final String id;
  final DoseOutcome outcome;

  final DateTime? takenAt;
  final DoseSkipReason? skipReason;
  final String? skipReasonNote;

  final DateTime recordedAt;

  final String? recordedByAccountId;
  final String? recordedByName;
  final String? recordedByAvatarCode;

  @override
  List<Object?> get props => [
    id,
    outcome,
    takenAt,
    skipReason,
    skipReasonNote,
    recordedAt,
    recordedByAccountId,
    recordedByName,
    recordedByAvatarCode,
  ];
}

extension DoseOccurrenceCopies on DoseOccurrence {
  DoseOccurrence withRecord(DoseRecord value) => DoseOccurrence(
    planId: planId,
    scheduleId: scheduleId,
    scheduledOn: scheduledOn,
    time: time,
    name: name,
    strengthValue: strengthValue,
    strengthUnit: strengthUnit,
    dosageForm: dosageForm,
    doseValue: doseValue,
    doseUnit: doseUnit,
    missedAfterMinutes: missedAfterMinutes,
    instructions: instructions,
    reason: reason,
    record: value,
    timingState: null,
  );

  DoseOccurrence withSnooze(SharedSnooze? value) => DoseOccurrence(
    planId: planId,
    scheduleId: scheduleId,
    scheduledOn: scheduledOn,
    time: time,
    name: name,
    strengthValue: strengthValue,
    strengthUnit: strengthUnit,
    dosageForm: dosageForm,
    doseValue: doseValue,
    doseUnit: doseUnit,
    missedAfterMinutes: missedAfterMinutes,
    instructions: instructions,
    reason: reason,
    record: record,
    timingState: timingState,
    snooze: value,
  );
}

String doseSnoozeKey(String circleId, DoseOccurrence dose) {
  final DateTime day = dose.scheduledOn;
  return '$circleId|${dose.scheduleId}|${day.year}-${day.month}-${day.day}';
}
