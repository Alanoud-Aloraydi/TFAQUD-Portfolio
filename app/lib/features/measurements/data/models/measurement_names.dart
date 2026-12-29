import 'package:app/core/network/api_names.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';

// An item this version of the app does not know yet
class UnknownMeasurementValue implements Exception {
  const UnknownMeasurementValue(this.value);

  final Object? value;

  @override
  String toString() => 'UnknownMeasurementValue($value)';
}

List<T> knownMeasurementItems<T>(
  List<dynamic> values,
  T Function(Map<String, dynamic> json) parse,
) => <T>[
  for (final dynamic item in values)
    ?_known(() => parse(item as Map<String, dynamic>)),
];

T? _known<T>(T Function() parse) {
  try {
    return parse();
  } on UnknownMeasurementValue {
    return null;
  }
}

extension MeasurementKindName on MeasurementKind {
  String get kindName => this == MeasurementKind.bp ? 'blood_pressure' : name;
}

MeasurementKind measurementKindOf(Object? name) =>
    MeasurementKind.values.where((kind) => kind.kindName == name).firstOrNull ??
    (throw UnknownMeasurementValue(name));

MeasurementStatus measurementStatusOf(Object? name) =>
    MeasurementStatus.values.byApiName(name) ??
    (throw UnknownMeasurementValue(name));

MeasurementOutcome measurementOutcomeOf(Object? name) =>
    MeasurementOutcome.values.byApiName(name) ??
    (throw UnknownMeasurementValue(name));
