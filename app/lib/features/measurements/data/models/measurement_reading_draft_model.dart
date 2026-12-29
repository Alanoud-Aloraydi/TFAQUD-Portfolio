import 'package:app/features/measurements/data/models/measurement_names.dart';
import 'package:app/core/network/api_names.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading_draft.dart';

extension MeasurementReadingDraftJson on MeasurementReadingDraft {
  Map<String, dynamic> toJson() => {
    'kind': kind.kindName,
    'outcome': outcome.apiName,
    'measured_at': measuredAt?.toUtc().toIso8601String(),
    if (kind == MeasurementKind.glucose)
      'glucose_value': valueOne
    else ...{
      'systolic_value': valueOne,
      'diastolic_value': valueTwo,
    },
    'conditions': conditions,
    if (otherCondition != null && conditions.contains('other'))
      'other_text': otherCondition,
    'note': note,
    'skip_reason_code': skipReason?.apiName,
    'skip_reason_note': skipReasonNote,
  };
}
