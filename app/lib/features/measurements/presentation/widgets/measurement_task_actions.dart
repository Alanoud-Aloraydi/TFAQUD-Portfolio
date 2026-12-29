import 'package:app/features/measurements/domain/entities/measurement_snooze.dart';
import 'package:app/features/snoozes/presentation/widgets/snooze_task_button.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/theme/components/task_button_role.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/task_button.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_answer.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_reading_sheet.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class MeasurementTaskActions extends StatelessWidget {
  const MeasurementTaskActions({
    super.key,
    required this.task,
    this.circleId,
    this.superseded = false,
    this.sayWhy = true,
  });

  final MeasurementOccurrence task;

  final String? circleId;
  final bool superseded;
  final bool sayWhy;

  @override
  Widget build(BuildContext context) {
    final Widget buttons = TaskButtonGrid(
      answer: superseded
          ? null
          : TaskButton(
              role: TaskButtonRole.answer,
              icon: CupertinoIcons.checkmark,
              label: context.tr('measurements.record_reading'),
              onPressed: () =>
                  showMeasurementReadingSheet(context, occurrence: task),
            ),
      choices: <Widget>[
        if (!superseded && circleId != null)
          SnoozeTaskButton(
            task: task.snoozable(circleId!),
            shared: task.snooze,
            limit: () => task.snoozeRoom(
              PatientClockScope.of(context),
              DateTime.now().toUtc(),
            ),
          ),
        TaskButton(
          role: TaskButtonRole.skip,
          icon: CupertinoIcons.minus_circle,
          label: context.tr('measurements.skip'),
          onPressed: () => skipMeasurement(context, task),
        ),
      ],
    );
    if (!superseded || !sayWhy) return buttons;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          context.tr('measurements.superseded'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        buttons,
      ],
    );
  }
}

String measurementLateLine(BuildContext context, MeasurementOccurrence task) {
  final MeasurementReading? record = task.record;
  if (record == null) {
    return context.tr('today_dashboard.status.recorded_late');
  }
  final DateTime scheduled = PatientClockScope.of(context)
      .momentOf(task.scheduledOn, task.time);
  final Duration late = (record.measuredAt ?? record.recordedAt)
      .toUtc()
      .difference(scheduled.toUtc());
  return context.tr(
    'today_dashboard.status.late_line',
    args: <String>[lateByText(context, late)],
  );
}

bool isOlderMeasurementTask(BuildContext context, MeasurementOccurrence task) {
  final DateTime yesterday = DateUtils.dateOnly(
    PatientClockScope.of(context).today(),
  ).subtract(const Duration(days: 1));
  return DateUtils.dateOnly(task.scheduledOn).isBefore(yesterday);
}
