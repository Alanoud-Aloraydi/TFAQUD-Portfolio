import 'package:app/core/localization/arabic_names.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/forms/weekday_selector.dart';
import 'package:app/core/widgets/layout/inset_block.dart';
import 'package:app/core/widgets/layout/inset_row.dart';
import 'package:app/core/widgets/layout/inset_text_row.dart';
import 'package:app/core/widgets/navigation/glass_segmented_control.dart';
import 'package:app/core/widgets/pickers/time_picker_sheet.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:app/features/medications/presentation/cubit/medication_form_data.dart';
import 'package:app/features/medications/presentation/widgets/medication_dose_row.dart';
import 'package:app/features/medications/presentation/widgets/medication_interval_picker.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class MedicationScheduleEditor extends StatelessWidget {
  const MedicationScheduleEditor({
    super.key,
    required this.index,
    required this.data,
    required this.units,
    required this.onChanged,
    this.onRemove,
    this.issue,
    this.startsOn,
  });

  final int index;
  final ScheduleFormData data;
  final List<DoseUnit> units;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;
  final MedicationFormIssue? issue;

  final DateTime? startsOn;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MedicationScheduleHeader(index: index, onRemove: onRemove),
        MedicationScheduleTimeRow(data: data, onChanged: onChanged),
        MedicationDoseRow(
          data: data,
          units: units,
          issue: issue,
          onChanged: onChanged,
        ),
        Focus(
          focusNode: data.weekdaysFocus,
          child: MedicationRepeatBlock(
            data: data,
            issue: issue,
            startsOn: startsOn,
            onChanged: onChanged,
          ),
        ),
        InsetTextRow(
          label: context.tr('medications.dose_note'),
          hint: context.tr('medications.dose_note_hint'),
          controller: data.instructionsController,
          maxLength: 250,
          maxLines: 2,
          onChanged: (_) => onChanged(),
        ),
      ],
    );
  }
}

class MedicationRepeatBlock extends StatelessWidget {
  const MedicationRepeatBlock({
    super.key,
    required this.data,
    required this.onChanged,
    this.issue,
    this.startsOn,
  });

  final ScheduleFormData data;
  final VoidCallback onChanged;
  final MedicationFormIssue? issue;
  final DateTime? startsOn;

  @override
  Widget build(BuildContext context) {
    final bool interval = data.repeat == ScheduleRepeat.interval;
    return InsetBlock(
      semanticLabel: context.tr('medications.repeat'),
      errorText: issue?.field == MedicationFormField.weekdays
          ? context.tr('medications.weekday_required')
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlassSegmentedControl<ScheduleRepeat>(
            segments: <ScheduleRepeat, String>{
              ScheduleRepeat.weekly: context.tr('medications.repeat_weekly'),
              ScheduleRepeat.interval: context.tr(
                'medications.repeat_interval',
              ),
            },
            selected: data.repeat,
            onChanged: (ScheduleRepeat repeat) {
              data.repeat = repeat;
              onChanged();
            },
          ),
          const SizedBox(height: AppSpacing.md),
          if (interval)
            MedicationIntervalPicker(
              data: data,
              startsOn: startsOn,
              onChanged: onChanged,
            )
          else
            MedicationWeekdaysField(data: data, onChanged: onChanged),
        ],
      ),
    );
  }
}

class MedicationWeekdaysField extends StatelessWidget {
  const MedicationWeekdaysField({
    super.key,
    required this.data,
    required this.onChanged,
  });

  final ScheduleFormData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => WeekdaySelector(
    selected: data.weekdays,
    onChanged: (Set<int> days) {
      data.weekdays
        ..clear()
        ..addAll(days);
      onChanged();
    },
  );
}

class MedicationScheduleHeader extends StatelessWidget {
  const MedicationScheduleHeader({
    super.key,
    required this.index,
    this.onRemove,
  });

  final int index;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? remove = onRemove;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.lg,
        end: AppSpacing.sm,
        top: AppSpacing.md,
        bottom: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.tr(
                'medications.schedule_number',
                args: [(index + 1).toString()],
              ),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          if (remove != null)
            IconButton(
              tooltip: context.tr('medications.remove_schedule'),
              onPressed: remove,
              color: AppSemanticColors.statusError,
              icon: const Icon(CupertinoIcons.delete),
            ),
        ],
      ),
    );
  }
}

class MedicationScheduleTimeRow extends StatelessWidget {
  const MedicationScheduleTimeRow({
    super.key,
    required this.data,
    required this.onChanged,
  });

  final ScheduleFormData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return InsetRow(
      label: context.tr('medications.time'),
      value: clockText(scheduleTimeCode(data.time)),
      onTap: () => _selectTime(context),
    );
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? selected = await showTafaqodTimeSheet(
      context,
      initialTime: data.time,
      title: context.tr('medications.select_time'),
    );
    if (selected == null) return;
    data.time = selected;
    onChanged();
  }
}

String scheduleTimeCode(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';
