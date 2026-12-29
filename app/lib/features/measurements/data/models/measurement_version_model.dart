import 'package:app/features/measurements/domain/entities/measurement_version.dart';

abstract final class MeasurementTimeModel {
  static MeasurementTime fromJson(Map<String, dynamic> json) => MeasurementTime(
    time: json['time_of_day'] as String,
    measurementState: json['measurement_state'] as String?,
  );
}

abstract final class MeasurementVersionModel {
  static MeasurementVersion fromJson(Map<String, dynamic> json) {
    final List<MeasurementTime> times = (json['times'] as List<dynamic>)
        .map(
          (item) => MeasurementTimeModel.fromJson(item as Map<String, dynamic>),
        )
        .toList();
    return MeasurementVersion(
      id: json['id'] as String,
      number: json['version_number'] as int,
      effectiveFromOn: DateTime.parse(json['effective_from_on'] as String),
      time: times.first.time,
      weekdays: (json['weekdays'] as List<dynamic>).cast<int>(),
      missedAfterMinutes: json['missed_after_minutes'] as int,
      times: times,
    );
  }
}

extension MeasurementTimeJson on MeasurementTime {
  Map<String, dynamic> toJson() => {
    'time_of_day': time,
    'measurement_state': measurementState,
  };
}
