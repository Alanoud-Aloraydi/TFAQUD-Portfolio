import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:equatable/equatable.dart';

class MeasurementReading extends Equatable {
  const MeasurementReading({
    required this.id,
    required this.kind,
    required this.outcome,
    required this.recordedAt,
    this.measuredAt,
    this.valueOne,
    this.valueTwo,
    this.conditions = const <String>[],
    this.otherCondition,
    this.note,
    this.skipReason,
    this.skipReasonNote,
    this.outsideTarget,
    this.level,
    this.range,
    this.followedUpAt,
    this.scheduledOn,
    this.scheduledTime,
    this.planVersionId,
    this.recordedByAccountId,
    this.recordedByName,
    this.recordedByAvatarCode,
  });

  final String id;
  final MeasurementKind kind;
  final MeasurementOutcome outcome;
  final DateTime recordedAt;
  final DateTime? measuredAt;
  final int? valueOne;
  final int? valueTwo;

  final List<String> conditions;

  final String? otherCondition;
  final String? note;
  final MeasurementSkipReason? skipReason;
  final String? skipReasonNote;

  final bool? outsideTarget;

  final MeasurementLevel? level;

  final ReadingRange? range;
  final DateTime? followedUpAt;
  final DateTime? scheduledOn;

  final String? scheduledTime;
  final String? planVersionId;

  final String? recordedByAccountId;
  final String? recordedByName;
  final String? recordedByAvatarCode;

  String get valueText =>
      kind == MeasurementKind.bp ? '$valueOne/$valueTwo' : '$valueOne';

  String spokenValue(String over) =>
      kind == MeasurementKind.bp ? '$valueOne $over $valueTwo' : '$valueOne';

  @override
  List<Object?> get props => [
    id,
    kind,
    outcome,
    recordedAt,
    measuredAt,
    valueOne,
    valueTwo,
    conditions,
    otherCondition,
    note,
    skipReason,
    skipReasonNote,
    outsideTarget,
    level,
    range,
    followedUpAt,
    scheduledOn,
    scheduledTime,
    planVersionId,
    recordedByAccountId,
    recordedByName,
    recordedByAvatarCode,
  ];
}
