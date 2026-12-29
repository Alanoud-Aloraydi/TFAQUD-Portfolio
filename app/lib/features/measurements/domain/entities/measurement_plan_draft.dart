import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/features/measurements/domain/entities/measurement_version.dart';

class MeasurementPlanDraft {
  const MeasurementPlanDraft({
    required this.kind,
    required this.times,
    required this.weekdays,
    required this.startsOn,
    required this.missedAfterMinutes,
  });

  final MeasurementKind kind;

  final List<MeasurementTime> times;
  final List<int> weekdays;
  final DateTime startsOn;
  final int missedAfterMinutes;
}

extension MeasurementPlanStart on MeasurementPlan {
  DateTime get startsOn => <MeasurementVersion>[version, ...history]
      .map((MeasurementVersion item) => item.effectiveFromOn)
      .reduce((DateTime a, DateTime b) => a.isBefore(b) ? a : b);
}

extension MeasurementPlanCondition on MeasurementPlan {
  String? get singleCondition => version.readingTimes.length == 1
      ? version.readingTimes.single.measurementState
      : null;
}

abstract final class MeasurementLimits {
  static const int systolicLow = 60;
  static const int systolicHigh = 260;

  static const int diastolicLow = 30;
  static const int diastolicHigh = 160;

  static const int glucoseLow = 20;
  static const int glucoseHigh = 600;

  static bool glucose(int value) => value >= glucoseLow && value <= glucoseHigh;

  static bool pressure(int systolic, int diastolic) =>
      systolic >= systolicLow &&
      systolic <= systolicHigh &&
      diastolic >= diastolicLow &&
      diastolic <= diastolicHigh &&
      systolic > diastolic;

  static bool reading(MeasurementKind kind, int one, int? two) =>
      kind == MeasurementKind.glucose
      ? two == null && glucose(one)
      : two != null && pressure(one, two);
}
