import 'package:app/core/localization/medication_format.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class DoseStrengthLine extends StatelessWidget {
  const DoseStrengthLine({
    super.key,
    required this.name,
    required this.strengthValue,
    required this.strengthUnit,
  });

  final String name;
  final double strengthValue;
  final StrengthUnit strengthUnit;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      children: <Widget>[
        Text(name, style: text.titleMedium),
        Text(
          '${formatMedicationNumber(strengthValue)} '
          '${context.tr('medications.strength_display.${strengthUnit.name}')}',
          style: text.labelSmall,
        ),
      ],
    );
  }
}

String doseStrengthText(BuildContext context, DoseOccurrence occurrence) =>
    strengthText(context, occurrence.strengthValue, occurrence.strengthUnit);

String strengthText(BuildContext context, double value, StrengthUnit unit) =>
    '${formatMedicationNumber(value)} '
    '${context.tr('medications.strength_display.${unit.name}')}';
