import 'package:app/core/constants/plan_status.dart';
import 'package:app/core/constants/plan_limits.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:app/features/medications/domain/entities/medication_version.dart';
import 'package:equatable/equatable.dart';

export 'package:app/features/medications/domain/entities/medication_schedule_draft.dart';
export 'package:app/features/medications/domain/entities/medication_version.dart';

class MedicationPlan extends Equatable {
  const MedicationPlan({
    required this.id,
    required this.createdAt,
    required this.version,
    this.pendingVersion,
    this.discontinuedAt,
    this.lastRecord,
    this.history = const [],
    this.createdByAccountId,
    this.createdByName,
    this.createdByAvatarCode,
    this.lastEditedByName,
    this.lastEditedByAccountId,
    this.lastEditedByAvatarCode,
  });

  final String id;
  final DateTime createdAt;
  final DateTime? discontinuedAt;
  final MedicationVersion version;
  final MedicationVersion? pendingVersion;
  final MedicationLastRecord? lastRecord;
  final List<MedicationVersion> history;

  final String? createdByAccountId;
  final String? createdByName;
  final String? createdByAvatarCode;

  final String? lastEditedByName;
  final String? lastEditedByAccountId;
  final String? lastEditedByAvatarCode;

  bool isPreviousOn(DateTime day) =>
      discontinuedAt != null ||
      (version.endsOn != null && version.endsOn!.isBefore(day));

  bool isScheduledOn(DateTime day) => version.effectiveFromOn.isAfter(day);

  @override
  List<Object?> get props => [
    id,
    createdAt,
    discontinuedAt,
    version,
    pendingVersion,
    lastRecord,
    history,
    createdByAccountId,
    createdByName,
    createdByAvatarCode,
    lastEditedByName,
    lastEditedByAccountId,
    lastEditedByAvatarCode,
  ];
}

extension MedicationPlanStatus on MedicationPlan {
  PlanStatus statusOn(DateTime day) {
    if (discontinuedAt != null) return PlanStatus.stopped;
    if (isPreviousOn(day)) return PlanStatus.completed;
    if (isScheduledOn(day)) return PlanStatus.scheduled;
    return PlanStatus.active;
  }
}

class MedicationPlanDraft extends Equatable {
  MedicationPlanDraft({
    required this.name,
    required this.strengthValue,
    required this.strengthUnit,
    required this.dosageForm,
    required this.startsOn,
    required List<MedicationScheduleDraft> schedules,
    this.missedAfterMinutes = PlanLimits.defaultMissedAfterMinutes,
    this.reason,
    this.instructions,
    this.endsOn,
    this.effectiveFromOn,
  }) : schedules = List.unmodifiable(schedules);

  final String name;
  final double strengthValue;
  final StrengthUnit strengthUnit;
  final DosageForm dosageForm;
  final String? reason;
  final String? instructions;
  final DateTime startsOn;
  final DateTime? endsOn;
  final DateTime? effectiveFromOn;
  final List<MedicationScheduleDraft> schedules;
  final int missedAfterMinutes;
  @override
  List<Object?> get props => [
    name,
    strengthValue,
    strengthUnit,
    dosageForm,
    reason,
    instructions,
    startsOn,
    endsOn,
    effectiveFromOn,
    schedules,
    missedAfterMinutes,
  ];
}
