import 'package:app/core/reminders/shared_snooze.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/core/localization/greeting.dart';
import 'package:app/core/localization/medication_format.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/appointments/presentation/widgets/appointment_texts.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/presentation/widgets/dose_text.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:app/features/simplified_mode/domain/entities/prayer_period.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_contact_lines.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

export 'package:app/features/simplified_mode/presentation/widgets/simplified_contact_lines.dart';

String simplifiedPeriod(BuildContext context, PrayerPeriod period) =>
    context.tr('simplified_mode.period.${period.name}');

String simplifiedPeriodHint(BuildContext context, PrayerPeriod period) =>
    context.tr('simplified_mode.period_hint.${period.name}');

String simplifiedGreeting(
  BuildContext context,
  String? name,
  DateTime now,
  PrayerDay? prayers,
) => greeting(
  context,
  PatientClockScope.of(context).wallTime(now),
  name,
  fajr: prayers?.times[Prayer.fajr],
  dhuhr: prayers?.times[Prayer.dhuhr],
);

String? simplifiedSnoozed(
  BuildContext context,
  Map<String, TaskSnooze> snoozes,
  String circleId,
  TodayTask task,
) {
  if (task.status == TodayTaskStatus.done) return null;
  final TaskSnooze? snooze = snoozes[task.snoozeKey(circleId)];
  if (snooze != null) {
    return context.tr(
      'simplified_mode.snoozed_until',
      args: <String>[simplifiedClockAt(context, snooze.at)],
    );
  }
  final SharedSnooze? shared = task.dose?.snooze ?? task.measurement?.snooze;
  if (shared == null || !shared.waitsAt(DateTime.now())) return null;
  final String at = simplifiedClockAt(context, shared.remindAt);
  final String? name = shared.byName;
  return name == null
      ? context.tr('simplified_mode.snoozed_shared', args: <String>[at])
      : context.tr('simplified_mode.snoozed_by', args: <String>[at, name]);
}

String simplifiedDoseAmount(BuildContext context, DoseOccurrence dose) {
  if (dose.doseValue == 1) {
    return context.tr('simplified_mode.dose_one.${dose.doseUnit.name}');
  }
  return formatMedicationDose(context, dose.doseValue, dose.doseUnit);
}

String simplifiedStrength(BuildContext context, DoseOccurrence dose) =>
    '${formatMedicationNumber(dose.strengthValue)} '
    '${context.tr('medications.strength_display.${dose.strengthUnit.name}')}';

String simplifiedMeasurementTitle(BuildContext context, MeasurementKind kind) =>
    context.tr('simplified_mode.measure_${kind.name}');

String simplifiedTaskTitle(BuildContext context, TodayTask task) =>
    switch (task.kind) {
      TodayTaskKind.medication => task.dose!.name,
      TodayTaskKind.measurement => simplifiedMeasurementTitle(
        context,
        task.measurement!.kind,
      ),
      TodayTaskKind.appointment => appointmentTitle(context, task.appointment!),
    };
