import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/core/widgets/status/status_badge.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/entities/dose_retention.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

class DoseRowStatus {
  const DoseRowStatus({
    required this.label,
    required this.tone,
    required this.unrecorded,
    this.lateBy,
  });

  factory DoseRowStatus.of(
    BuildContext context,
    DoseOccurrence occurrence,
    DateTime now,
  ) {
    final DoseTimingState? timing = medicationTimingState(occurrence, now);
    final DoseRecord? record = occurrence.record;
    final String label = record == null
        ? context.tr('today_dashboard.status.${timing!.name}')
        : record.outcome == DoseOutcome.skipped
        ? context.tr('today_dashboard.status.skipped')
        : context.tr('today_dashboard.status.taken');
    final bool waiting =
        timing == DoseTimingState.due || timing == DoseTimingState.late;
    final bool unrecorded = timing == DoseTimingState.missed;
    return DoseRowStatus(
      label: label,
      lateBy: doseLateLine(context, occurrence),
      tone: switch (record?.outcome) {
        DoseOutcome.taken => StatusTone.success,
        DoseOutcome.skipped => StatusTone.muted,
        null => waiting || unrecorded ? StatusTone.attention : StatusTone.info,
      },
      unrecorded: record == null && unrecorded,
    );
  }

  final String label;
  final StatusTone tone;
  final bool unrecorded;

  final String? lateBy;
}

String? doseLateLine(BuildContext context, DoseOccurrence occurrence) {
  final DoseRecord? record = occurrence.record;
  final PatientClock clock = PatientClockScope.of(context);
  final DateTime? takenAt = record?.takenAt;
  if (record?.outcome != DoseOutcome.taken ||
      takenAt == null ||
      !occurrence.isTakenLate(clock)) {
    return null;
  }
  final Duration late = takenAt.toUtc().difference(
    clock.momentOf(occurrence.scheduledOn, occurrence.time).toUtc(),
  );
  return context.tr(
    'today_dashboard.status.late_line',
    args: <String>[lateByText(context, late)],
  );
}

String doseSkipReasonText(BuildContext context, DoseRecord record) {
  return doseSkipReasonLabel(context, record.skipReason, record.skipReasonNote);
}

String doseSkipReasonLabel(
  BuildContext context,
  DoseSkipReason? reason,
  String? note,
) {
  if (reason == null) return '';
  if (reason == DoseSkipReason.other && note?.isNotEmpty == true) return note!;
  return context.tr('medications.skip_reason.${reason.name}');
}
