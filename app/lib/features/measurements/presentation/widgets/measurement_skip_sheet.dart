import 'package:app/core/widgets/overlays/skip_reason_sheet.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading_draft.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

Future<MeasurementReadingDraft?> selectSkippedMeasurement(
  BuildContext context,
  MeasurementKind kind,
) async {
  final SkipReasonChoice<MeasurementSkipReason>? choice =
      await showSkipReasonSheet(
        context,
        title: context.tr('measurements.skip_title'),
        message: context.tr('measurements.skip_reason_optional'),
        reasons: <MeasurementSkipReason, String>{
          for (final MeasurementSkipReason reason
              in MeasurementSkipReason.values)
            reason: context.tr('measurements.skip_reason.${reason.name}'),
        },
        other: MeasurementSkipReason.other,
        noteLabel: context.tr('measurements.skip_reason_note'),
        confirmLabel: context.tr('measurements.skip_confirm'),
      );
  if (choice == null) return null;
  return MeasurementReadingDraft(
    kind: kind,
    outcome: MeasurementOutcome.skipped,
    skipReason: choice.reason,
    skipReasonNote: choice.note,
  );
}

String measurementSkipReasonText(
  BuildContext context,
  MeasurementReading reading,
) {
  final MeasurementSkipReason? reason = reading.skipReason;
  if (reason == null) return '';
  final String? note = reading.skipReasonNote;
  if (reason == MeasurementSkipReason.other && note?.isNotEmpty == true) {
    return note!;
  }
  return context.tr('measurements.skip_reason.${reason.name}');
}
