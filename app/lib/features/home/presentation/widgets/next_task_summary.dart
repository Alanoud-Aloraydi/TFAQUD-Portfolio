import 'package:app/core/localization/arabic_names.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/localization/medication_format.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/care_visuals.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/features/appointments/presentation/widgets/appointment_kind_choices.dart';
import 'package:app/features/appointments/presentation/widgets/appointment_texts.dart';
import 'package:app/features/home/presentation/widgets/today_next_task.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/medications/presentation/widgets/medication_photo_circle.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class NextTaskSummary extends StatelessWidget {
  const NextTaskSummary({
    super.key,
    required this.task,
    required this.circleId,
    required this.now,
  });

  final NextTask task;
  final String circleId;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final measurement = task.measurement;
    final appointment = task.appointment;
    final minutes = (task.at.difference(now).inSeconds + 59) ~/ 60;
    final relative = afterDuration(context, minutes);
    final time =
        task.medication?.time ?? measurement?.time ?? appointment!.time;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NextTaskHeader(task: task, circleId: circleId),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${context.tr('common.weekdays.${task.at.weekday}')} '
            '${formatMedicationDate(context, task.at)}، '
            '${clockText(time)}',
            semanticsLabel: spoken(
              '${context.tr('common.weekdays.${task.at.weekday}')} '
              '${formatMedicationDate(context, task.at)}، '
              '${clockText(time)}',
            ),
          ),
          if (minutes < 2880)
            Text(relative, style: Theme.of(context).textTheme.titleMedium),
          if (appointment != null)
            Text(appointmentCompanionLine(context, appointment)),
        ],
      ),
    );
  }
}

String nextTaskTitle(BuildContext context, NextTask task) {
  final measurement = task.measurement;
  return task.medication?.name ??
      (measurement == null
          ? appointmentTitle(context, task.appointment!)
          : context.tr(
              measurement.kind == MeasurementKind.bp
                  ? 'measurements.bp'
                  : 'measurements.glucose',
            ));
}

(String headerKey, IconData icon, Color iconBackground) nextTaskLook(
  NextTask task,
) => task.medication != null
    ? (
        'today_dashboard.next_medication',
        CareVisuals.medicationIcon,
        CareVisuals.medicationTile,
      )
    : task.measurement != null
    ? (
        'today_dashboard.next_measurement',
        CareVisuals.measurementIcon,
        CareVisuals.measurementTile,
      )
    : (
        'today_dashboard.next_appointment',
        appointmentKindIcon(task.appointment!.kind),
        CareVisuals.appointmentTile,
      );

class NextTaskHeader extends StatelessWidget {
  const NextTaskHeader({super.key, required this.task, required this.circleId});

  final NextTask task;
  final String circleId;

  @override
  Widget build(BuildContext context) {
    final title = nextTaskTitle(context, task);
    final (String headerKey, IconData icon, Color iconBackground) =
        nextTaskLook(task);
    final Widget mark = Container(
      width: AppSizes.avatar,
      height: AppSizes.avatar,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: iconBackground, shape: BoxShape.circle),
      child: Icon(
        icon,
        size: AppSizes.iconSmall,
        color: AppSettingsTileColors.onTile,
      ),
    );
    final String? planId = task.medication?.planId;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: planId == null
              ? mark
              : MedicationPhotoCircle(
                  circleId: circleId,
                  planId: planId,
                  size: AppSizes.avatar,
                  fallback: mark,
                ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(headerKey),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ),
      ],
    );
  }
}
