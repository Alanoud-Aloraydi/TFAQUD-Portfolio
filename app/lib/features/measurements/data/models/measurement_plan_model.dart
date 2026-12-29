import 'package:app/features/measurements/data/models/measurement_names.dart';
import 'package:app/features/measurements/data/models/measurement_version_model.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';

abstract final class MeasurementPlanModel {
  static MeasurementPlan fromJson(Map<String, dynamic> json) {
    final createdBy = json['created_by'] as Map<String, dynamic>?;
    final lastEditedBy = json['last_edited_by'] as Map<String, dynamic>?;
    return MeasurementPlan(
      id: json['id'] as String,
      kind: measurementKindOf(json['kind']),
      version: MeasurementVersionModel.fromJson(
        json['version'] as Map<String, dynamic>,
      ),
      pendingVersion: json['pending_version'] == null
          ? null
          : MeasurementVersionModel.fromJson(
              json['pending_version'] as Map<String, dynamic>,
            ),
      history: (json['history'] as List<dynamic>)
          .map(
            (value) =>
                MeasurementVersionModel.fromJson(value as Map<String, dynamic>),
          )
          .toList(),
      stoppedAt: json['stopped_at'] == null
          ? null
          : DateTime.parse(json['stopped_at'] as String),
      createdByAccountId: createdBy?['account_id'] as String?,
      createdByName: createdBy?['name'] as String?,
      createdByAvatarCode: createdBy?['avatar_code'] as String?,
      lastEditedByName: lastEditedBy?['name'] as String?,
      lastEditedByAccountId: lastEditedBy?['account_id'] as String?,
      lastEditedByAvatarCode: lastEditedBy?['avatar_code'] as String?,
    );
  }
}
