import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/widgets/layout/inset_text_row.dart';
import 'package:app/core/widgets/status/status_badge.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_level.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ReadingNumberField extends StatelessWidget {
  const ReadingNumberField({
    super.key,
    required this.label,
    required this.unit,
    required this.controller,
    required this.onChanged,
    this.last = true,
    this.errorText,
  });

  final String label;

  final String unit;
  final TextEditingController controller;
  final VoidCallback onChanged;

  final bool last;

  final String? errorText;

  @override
  Widget build(BuildContext context) => InsetTextRow(
    label: label,
    controller: controller,
    onChanged: (_) => onChanged(),
    keyboardType: TextInputType.number,
    textInputAction: last ? TextInputAction.done : TextInputAction.next,
    inputFormatters: <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(3),
    ],
    errorText: errorText,
    trailing: Text(
      unit,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: context.tokens.textSecondary),
    ),
  );
}

class ReadingStatusPill extends StatelessWidget {
  const ReadingStatusPill({super.key, required this.reading});

  final MeasurementReading reading;

  @override
  Widget build(BuildContext context) {
    if (reading.level case final level?) {
      return MeasurementLevelBadge(level: level, kind: reading.kind);
    }
    final bool? outside = reading.outsideTarget;
    if (outside == true) {
      return StatusBadge(
        icon: CupertinoIcons.exclamationmark_triangle,
        text: context.tr('measurements.outside_target'),
        tone: StatusTone.attention,
      );
    }
    return StatusBadge(
      icon: outside == false
          ? CupertinoIcons.checkmark_circle_fill
          : CupertinoIcons.minus_circle,
      text: context.tr(
        outside == false
            ? 'measurements.in_target'
            : 'measurements.without_target',
      ),
      tone: outside == false ? StatusTone.success : StatusTone.neutral,
    );
  }
}
