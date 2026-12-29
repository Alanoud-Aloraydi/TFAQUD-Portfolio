import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan_draft.dart';
import 'package:equatable/equatable.dart';

class SimplifiedReading extends Equatable {
  const SimplifiedReading({
    required this.kind,
    required this.valueOne,
    this.valueTwo,
    this.conditions = const <String>[],
    this.note,
  });

  final MeasurementKind kind;

  final int valueOne;

  final int? valueTwo;

  final List<String> conditions;

  final String? note;

  bool get isValid => MeasurementLimits.reading(kind, valueOne, valueTwo);

  @override
  List<Object?> get props => [kind, valueOne, valueTwo, conditions, note];
}

enum SimplifiedTextSize {
  normal(1),
  large(1.15),
  larger(1.3);

  const SimplifiedTextSize(this.factor);

  final double factor;
}
