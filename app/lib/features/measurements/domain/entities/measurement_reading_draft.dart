import 'package:app/features/measurements/domain/entities/measurement_kind.dart';

class MeasurementReadingDraft {
  const MeasurementReadingDraft({
    required this.kind,
    required this.outcome,
    this.measuredAt,
    this.valueOne,
    this.valueTwo,
    this.conditions = const <String>[],
    this.otherCondition,
    this.note,
    this.skipReason,
    this.skipReasonNote,
  });

  final MeasurementKind kind;
  final MeasurementOutcome outcome;
  final DateTime? measuredAt;
  final int? valueOne;
  final int? valueTwo;

  final List<String> conditions;

  final String? otherCondition;
  final String? note;
  final MeasurementSkipReason? skipReason;
  final String? skipReasonNote;
}
