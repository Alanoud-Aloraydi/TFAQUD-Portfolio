import 'package:app/features/measurements/presentation/cubit/measurement_plan_form_data.dart';
import 'package:app/core/localization/calendar_texts.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/forms/field_with_error.dart';
import 'package:app/core/widgets/forms/missed_after_field.dart';
import 'package:app/core/widgets/forms/weekday_selector.dart';
import 'package:app/core/widgets/layout/inset_block.dart';
import 'package:app/core/widgets/layout/inset_group.dart';
import 'package:app/core/widgets/layout/inset_row.dart';
import 'package:app/core/widgets/layout/plan_fact_group.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/core/widgets/pickers/date_wheel_choice.dart';
import 'package:app/features/measurements/domain/entities/measurement_version.dart';
import 'package:app/features/measurements/presentation/cubit/plan_schedule_draft.dart';
import 'package:app/features/measurements/presentation/widgets/plan_reading_rows.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class MeasurementPlanFormSchedule extends StatelessWidget {
  const MeasurementPlanFormSchedule({
    super.key,
    required this.form,
    required this.isNew,
  });

  final MeasurementPlanFormData form;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final PlanScheduleDraft schedule = form.schedule;
    return InsetGroup(
      header: context.tr('measurements.schedule'),
      children: [
        ...planReadingRows(
          readings: schedule.readings,
          kind: form.kind,
          errorKey: form.errorKey,
          onEdit: form.answer,
          onAdd: form.addReading,
        ),
        PlanDaysBlock(
          days: schedule.days,
          errorKey: form.errorKey,
          onEdit: form.answer,
        ),
        PlanStartRow(
          start: schedule.start,
          isNew: isNew,
          onPicked: (DateTime value) =>
              form.update(() => schedule.start = value),
        ),
        MissedAfterField(
          key: ValueKey<String>('missed-after-${form.kind.name}'),
          label: context.tr('measurements.missed_after'),
          minutes: schedule.missedAfter,
          showError: form.missedAfterChecked,
          onChanged: (int? minutes) =>
              form.update(() => schedule.missedAfter = minutes),
        ),
      ],
    );
  }
}

class MeasurementPlanPendingNote extends StatelessWidget {
  const MeasurementPlanPendingNote({super.key, required this.pending});

  final MeasurementVersion pending;

  @override
  Widget build(BuildContext context) => PlanInfoBox(
    emphasis: true,
    child: Text(
      context.tr(
        'measurements.pending_change',
        args: <String>[calendarDate(context, pending.effectiveFromOn)],
      ),
    ),
  );
}

class PlanDaysBlock extends StatelessWidget {
  const PlanDaysBlock({
    super.key,
    required this.days,
    required this.errorKey,
    required this.onEdit,
  });

  final Set<int> days;

  final String? errorKey;

  final void Function(VoidCallback change) onEdit;

  @override
  Widget build(BuildContext context) => FieldWithError(
    error: errorKey == 'measurements.days_required'
        ? context.tr(errorKey!)
        : null,
    child: InsetBlock(
      semanticLabel: context.tr('measurements.days'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('measurements.days')),
          const SizedBox(height: AppSpacing.sm),
          WeekdaySelector(
            selected: days,
            onChanged: (Set<int> chosen) => onEdit(() {
              days
                ..clear()
                ..addAll(chosen);
            }),
          ),
        ],
      ),
    ),
  );
}

class PlanStartRow extends StatelessWidget {
  const PlanStartRow({
    super.key,
    required this.start,
    required this.isNew,
    required this.onPicked,
  });

  final DateTime start;
  final bool isNew;
  final ValueChanged<DateTime> onPicked;

  @override
  Widget build(BuildContext context) {
    final String label = context.tr(
      isNew ? 'measurements.starts' : 'measurements.effective_start',
    );
    return InsetRow(
      label: label,
      value: calendarDate(context, start),
      onTap: () async {
        final earliest = PatientClockScope.of(context).today();
        final selected = await showTafaqodDateSheet(
          context,
          title: label,
          initialDate: start.isBefore(earliest) ? earliest : start,
          firstDate: earliest,
          lastDate: earliest.add(const Duration(days: 3650)),
        );
        if (selected != null && context.mounted) onPicked(selected);
      },
    );
  }
}
