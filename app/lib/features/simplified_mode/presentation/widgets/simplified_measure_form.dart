import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_measurement_state.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_measure_scaffold.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:flutter/material.dart';

class SimplifiedMeasureForm {
  MeasurementKind? kind;

  bool started = false;
  final Map<SimplifiedMeasureField, String> values =
      <SimplifiedMeasureField, String>{
        for (final SimplifiedMeasureField field
            in SimplifiedMeasureField.values)
          field: '',
      };
  SimplifiedMeasureField upperOrLower = SimplifiedMeasureField.upper;

  List<String> conditions = const <String>[];
  final TextEditingController note = TextEditingController();
  String? errorKey;

  SimplifiedMeasureField get active => kind == MeasurementKind.glucose
      ? SimplifiedMeasureField.glucose
      : upperOrLower;

  void type(String digit) {
    final String current = values[active]!;
    if (current.length < 3) values[active] = current + digit;
    errorKey = null;
  }

  void erase() {
    final String current = values[active]!;
    if (current.isNotEmpty) {
      values[active] = current.substring(0, current.length - 1);
    }
    errorKey = null;
  }

  void show(SimplifiedMeasurementState state, MeasurementKind? next) {
    kind = next;
    conditions = state.task?.measurementState == null
        ? const <String>[]
        : <String>[state.task!.measurementState!];
    errorKey = null;
  }
}

class SimplifiedMeasureFrame extends StatelessWidget {
  const SimplifiedMeasureFrame({
    super.key,
    required this.active,
    required this.small,
    required this.child,
  });

  final bool active;
  final bool small;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: small ? 76 : 116),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SimplifiedColors.surface,
        borderRadius: BorderRadius.circular(SimplifiedStyle.radius),
        border: Border.all(
          color: active ? SimplifiedColors.ink : SimplifiedColors.disabled,
          width: active ? 3 : 2,
        ),
      ),
      child: child,
    );
  }
}
