import 'package:app/features/measurements/domain/entities/measurement_version.dart';

import 'dart:async';

import 'package:app/core/navigation/routes.dart';
import 'package:app/features/measurements/domain/entities/measurement_conditions.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:app/features/measurements/presentation/cubit/reading_form_data.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_reading.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_measurement_cubit.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_cubit.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_chip.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_done_message.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_measure_form.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_measure_values.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

Future<void> saveSimplifiedMeasure(
  BuildContext context,
  SimplifiedMeasureForm form,
  VoidCallback onChanged,
) async {
  final SimplifiedReading? reading = simplifiedMeasureReading(form);
  if (reading == null || !reading.isValid) {
    form.errorKey = invalidReadingKey(form.kind ?? MeasurementKind.bp);
    onChanged();
    return;
  }
  final bool saved = await context.read<SimplifiedMeasurementCubit>().save(
    reading,
  );
  if (!saved || !context.mounted) return;
  _openDone(context, reading);
}

void _openDone(BuildContext context, SimplifiedReading reading) {
  final MeasurementLevel? level = context
      .read<SimplifiedMeasurementCubit>()
      .state
      .saved
      ?.level;
  unawaited(context.read<SimplifiedModeCubit>().load());
  context.pushReplacement(
    Routes.simplifiedDone,
    extra: reading.kind == MeasurementKind.glucose
        ? SimplifiedDoneMessage.glucose(reading.valueOne, level: level)
        : SimplifiedDoneMessage.bloodPressure(
            reading.valueOne,
            reading.valueTwo!,
            level: level,
          ),
  );
}

Widget simplifiedMeasureChips(
  BuildContext context,
  SimplifiedMeasureForm form, {
  required MeasurementKind kind,
  required VoidCallback onChanged,
}) => Wrap(
  spacing: 8,
  runSpacing: 8,
  children: <Widget>[
    for (final String code in _codes(form, kind))
      SimplifiedChip(
        context.tr('measurements.condition.$code'),
        selected: form.conditions.contains(code),
        onTap: () {
          form.conditions = MeasurementConditions.toggle(form.conditions, code);
          onChanged();
        },
      ),
  ],
);

List<String> _codes(SimplifiedMeasureForm form, MeasurementKind kind) {
  final List<String> offered = MeasurementConditions.offered(kind);
  return <String>[
    ...offered,
    for (final String code in form.conditions)
      if (!offered.contains(code)) code,
  ];
}
