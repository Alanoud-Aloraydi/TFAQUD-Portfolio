import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/entities/schedule_repeat.dart';
import 'package:equatable/equatable.dart';

class MedicationScheduleDraft extends Equatable {
  MedicationScheduleDraft({
    required this.time,
    required this.doseValue,
    required this.doseUnit,
    required List<int> weekdays,
    this.instructions,
    this.repeat = ScheduleRepeat.weekly,
    List<int> monthDays = const <int>[],
    this.intervalDays,
  }) : weekdays = List.unmodifiable(weekdays),
       monthDays = List.unmodifiable(monthDays);

  final String time;
  final double doseValue;
  final DoseUnit doseUnit;
  final List<int> weekdays;
  final String? instructions;
  final ScheduleRepeat repeat;
  final List<int> monthDays;
  final int? intervalDays;

  @override
  List<Object?> get props => [
    time,
    doseValue,
    doseUnit,
    weekdays,
    instructions,
    repeat,
    monthDays,
    intervalDays,
  ];
}

class MedicationLastRecord extends Equatable {
  const MedicationLastRecord({
    required this.outcome,
    required this.scheduledOn,
    required this.time,
    this.takenAt,
    this.skipReason,
    this.skipReasonNote,
    this.recordedByAccountId,
    this.recordedByName,
    this.recordedByAvatarCode,
  });

  final DoseOutcome outcome;
  final DateTime scheduledOn;
  final String time;
  final DateTime? takenAt;
  final DoseSkipReason? skipReason;
  final String? skipReasonNote;
  final String? recordedByAccountId;
  final String? recordedByName;
  final String? recordedByAvatarCode;

  @override
  List<Object?> get props => [
    outcome,
    scheduledOn,
    time,
    takenAt,
    skipReason,
    skipReasonNote,
    recordedByAccountId,
    recordedByName,
    recordedByAvatarCode,
  ];
}
