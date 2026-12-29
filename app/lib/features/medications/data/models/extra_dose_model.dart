import 'package:app/features/medications/data/models/medication_names.dart';
import 'package:app/features/medications/domain/entities/extra_dose.dart';

ExtraDose extraDoseFromJson(Map<String, dynamic> json) {
  final recordedBy = json['recorded_by'] as Map<String, dynamic>?;
  return ExtraDose(
    id: json['id'] as String,
    planId: json['plan_id'] as String,
    takenAt: DateTime.parse(json['taken_at'] as String).toLocal(),
    doseValue: double.parse(json['dose_value'] as String),
    doseUnit: doseUnitOf(json['dose_unit']),
    recordedByAccountId: recordedBy?['account_id'] as String?,
    recordedByName: recordedBy?['name'] as String?,
    recordedByAvatarCode: recordedBy?['avatar_code'] as String?,
  );
}

Map<String, Object?> extraDoseDraftToJson(ExtraDoseDraft draft) => {
  'plan_id': draft.planId,
  'taken_at': draft.takenAt.toUtc().toIso8601String(),
  'dose_value': draft.doseValue,
  'dose_unit': draft.doseUnit.unitName,
};
