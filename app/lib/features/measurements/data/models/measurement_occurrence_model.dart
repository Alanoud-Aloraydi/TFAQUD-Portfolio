import 'package:app/core/reminders/shared_snooze_model.dart';
import 'package:app/features/measurements/data/models/measurement_names.dart';
import 'package:app/features/measurements/data/models/measurement_reading_model.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';

abstract final class MeasurementOccurrenceModel {
  static MeasurementOccurrence fromJson(Map<String, dynamic> json) =>
      parseMeasurementOccurrence(json);
}

MeasurementOccurrence parseMeasurementOccurrence(Map<String, dynamic> json) =>
    MeasurementOccurrence(
      planId: json['plan_id'] as String,
      versionId: json['plan_version_id'] as String,
      kind: measurementKindOf(json['kind']),
      scheduledOn: DateTime.parse(json['scheduled_on'] as String),
      time: json['time_of_day'] as String,
      deadlineAt: DateTime.parse(json['deadline_at'] as String),
      status: measurementStatusOf(json['status']),
      measurementState: json['measurement_state'] as String?,
      record: json['reading'] == null
          ? null
          : MeasurementReadingModel.fromJson(
              json['reading'] as Map<String, dynamic>,
            ),
      snooze: SharedSnoozeModel.fromJson(json['snooze']),
    );
