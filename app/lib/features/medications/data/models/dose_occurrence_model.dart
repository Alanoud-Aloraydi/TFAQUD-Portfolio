import 'package:app/core/network/api_names.dart';
import 'package:app/core/reminders/shared_snooze_model.dart';
import 'package:app/features/medications/data/models/medication_names.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';

class DoseOccurrenceModel {
  const DoseOccurrenceModel(this._entity);

  final DoseOccurrence _entity;

  factory DoseOccurrenceModel.fromJson(Map<String, dynamic> json) {
    final recordJson = json['record'] as Map<String, dynamic>?;
    return DoseOccurrenceModel(
      DoseOccurrence(
        planId: json['plan_id'] as String,
        scheduleId: json['schedule_id'] as String,
        scheduledOn: DateTime.parse(json['scheduled_on'] as String),
        time: json['time_of_day'] as String,
        name: json['name'] as String,
        strengthValue: double.parse(json['strength_value'] as String),
        strengthUnit: strengthUnitOf(json['strength_unit']),
        dosageForm: DosageForm.values.byName(json['dosage_form'] as String),
        doseValue: double.parse(json['dose_value'] as String),
        doseUnit: doseUnitOf(json['dose_unit']),
        missedAfterMinutes: json['missed_after_minutes'] as int? ?? 60,
        instructions: json['instructions'] as String?,
        reason: json['reason_for_use'] as String?,
        timingState: json['timing_state'] == null
            ? null
            : DoseTimingState.values.byName(json['timing_state'] as String),
        record: recordJson == null
            ? null
            : DoseRecordModel.fromJson(recordJson).toEntity(),
        snooze: SharedSnoozeModel.fromJson(json['snooze']),
      ),
    );
  }

  DoseOccurrence toEntity() => _entity;
}

class DoseRecordModel {
  const DoseRecordModel(this._entity);

  final DoseRecord _entity;

  factory DoseRecordModel.fromJson(Map<String, dynamic> json) {
    final takenAt = json['taken_at'] as String?;
    final recordedBy = json['recorded_by'] as Map<String, dynamic>?;
    return DoseRecordModel(
      DoseRecord(
        id: json['id'] as String,
        outcome: DoseOutcome.values.byName(json['outcome'] as String),
        takenAt: takenAt == null ? null : DateTime.parse(takenAt).toLocal(),
        skipReason: doseSkipReasonOf(json['skip_reason_code']),
        skipReasonNote: json['skip_reason_note'] as String?,
        recordedAt: DateTime.parse(json['recorded_at'] as String).toLocal(),
        recordedByAccountId: recordedBy?['account_id'] as String?,
        recordedByName: recordedBy?['name'] as String?,
        recordedByAvatarCode: recordedBy?['avatar_code'] as String?,
      ),
    );
  }

  DoseRecord toEntity() => _entity;
}

extension DoseRecordDraftJson on DoseRecordDraft {
  Map<String, Object?> toJson() => {
    'outcome': outcome.name,
    'taken_at': takenAt?.toUtc().toIso8601String(),
    'skip_reason_code': skipReason?.apiName,
    'skip_reason_note': skipReasonNote,
  };
}
