import 'package:app/core/network/api_names.dart';
import 'package:app/features/measurements/data/models/measurement_names.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';

abstract final class NormalRangeModel {
  static NormalRange fromJson(Map<String, dynamic> json) => NormalRange(
    kind: measurementKindOf(json['kind']),
    profile: json['profile'] as String,
    state: json['state'] as String?,
    bands: [
      for (final dynamic item in json['bands'] as List<dynamic>)
        NormalBandModel.fromJson(item as Map<String, dynamic>),
    ],
  );
}

abstract final class NormalBandModel {
  static NormalBand fromJson(
    Map<String, dynamic> json, {
    MeasurementLevel? level,
  }) => NormalBand(
    level:
        level ??
        MeasurementLevel.values.byApiName(json['level']) ??
        MeasurementLevel.normal,
    glucoseLow: json['glucose_low'] as int?,
    glucoseHigh: json['glucose_high'] as int?,
    systolicLow: json['systolic_low'] as int?,
    systolicHigh: json['systolic_high'] as int?,
    diastolicLow: json['diastolic_low'] as int?,
    diastolicHigh: json['diastolic_high'] as int?,
  );
}

abstract final class NormalRangesModel {
  static NormalRanges fromJson(Map<String, dynamic> json) => NormalRanges(
    conditions: (json['conditions'] as List<dynamic>).cast<String>(),
    ranges: [
      for (final dynamic item in json['ranges'] as List<dynamic>)
        NormalRangeModel.fromJson(item as Map<String, dynamic>),
    ],
  );
}

abstract final class ReadingRangeModel {
  static ReadingRange? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    return ReadingRange(
      profile: value['profile'] as String,
      state: value['state'] as String?,
      normal: NormalBandModel.fromJson(value, level: MeasurementLevel.normal),
    );
  }
}
