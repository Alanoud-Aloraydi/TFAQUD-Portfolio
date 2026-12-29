import 'package:app/features/measurements/domain/entities/measurement_version.dart';
import 'package:app/core/network/api_names.dart';
import 'package:app/features/measurements/data/models/measurement_names.dart';
import 'package:app/features/measurements/data/models/normal_range_model.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';

abstract final class MeasurementReadingModel {
  static MeasurementReading fromJson(Map<String, dynamic> json) =>
      parseMeasurementReading(json);
}

MeasurementReading parseMeasurementReading(
  Map<String, dynamic> json,
) => MeasurementReading(
  id: json['id'] as String,
  kind: measurementKindOf(json['kind']),
  outcome: measurementOutcomeOf(json['outcome']),
  recordedAt: DateTime.parse(json['recorded_at'] as String),
  measuredAt: json['measured_at'] == null
      ? null
      : DateTime.parse(json['measured_at'] as String),
  valueOne: (json['glucose_value'] ?? json['systolic_value']) as int?,
  valueTwo: json['diastolic_value'] as int?,
  conditions: (json['conditions'] as List<dynamic>).cast<String>(),
  otherCondition: json['other_text'] as String?,
  note: json['note'] as String?,
  skipReason: MeasurementSkipReason.values.optionalByApiName(
    json['skip_reason_code'],
    unknown: MeasurementSkipReason.other,
  ),
  skipReasonNote: json['skip_reason_note'] as String?,
  outsideTarget: json['outside_target'] as bool?,
  level: MeasurementLevel.values.byApiName(json['level']),
  range: ReadingRangeModel.fromJson(json['normal_range']),
  followedUpAt: json['followed_up_at'] == null
      ? null
      : DateTime.parse(json['followed_up_at'] as String),
  scheduledOn: json['scheduled_on'] == null
      ? null
      : DateTime.parse(json['scheduled_on'] as String),
  scheduledTime: json['scheduled_time'] as String?,
  planVersionId: json['plan_version_id'] as String?,
  recordedByAccountId:
      (json['recorded_by'] as Map<String, dynamic>?)?['account_id'] as String?,
  recordedByName:
      (json['recorded_by'] as Map<String, dynamic>?)?['name'] as String?,
  recordedByAvatarCode:
      (json['recorded_by'] as Map<String, dynamic>?)?['avatar_code'] as String?,
);
