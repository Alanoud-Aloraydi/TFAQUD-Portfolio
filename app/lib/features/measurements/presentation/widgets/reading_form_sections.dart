import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/measurements/presentation/cubit/reading_form_data.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/forms/labeled_text_field.dart';
import 'package:app/core/widgets/layout/inset_block.dart';
import 'package:app/core/widgets/layout/inset_group.dart';
import 'package:app/core/widgets/layout/inset_text_row.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_ranges_cubit.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_condition_chips.dart';
import 'package:app/features/measurements/presentation/widgets/reading_titles.dart';
import 'package:app/features/measurements/presentation/widgets/reading_values_section.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ReadingFormSections extends StatelessWidget {
  const ReadingFormSections({
    super.key,
    required this.form,
    required this.kindFixed,
    required this.onSave,
  });

  final ReadingFormData form;
  final bool kindFixed;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final NormalRange? range = context
        .watch<MeasurementRangesCubit>()
        .state
        .ranges
        ?.of(form.kind, form.mealState);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReadingValuesSection(
          kind: form.kind,
          onKindChanged: kindFixed ? null : form.changeKind,
          systolic: form.systolic,
          diastolic: form.diastolic,
          glucose: form.glucose,
          onChanged: form.clearError,
          outOfRange: form.outOfRangeKey,
          range: range,
          level: range == null ? null : form.levelIn(range),
        ),
        const SizedBox(height: AppSpacing.lg),
        ReadingConditionsSection(
          kind: form.kind,
          selected: form.conditions,
          otherController: form.otherCondition,
          maxLength: ReadingFormData.otherConditionLength,
          onChanged: form.changeConditions,
        ),
        const SizedBox(height: AppSpacing.lg),
        ReadingTimeAndNote(
          time: form.timeAt(PatientClockScope.of(context)),
          onPicked: form.pickTime,
          noteController: form.note,
          errorKey: form.outOfRangeKey == null ? form.errorKey : null,
        ),
        ReadingSaveButton(onPressed: onSave),
      ],
    );
  }
}

class ReadingSaveButton extends StatelessWidget {
  const ReadingSaveButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        child: Text(context.tr('measurements.save_reading')),
      ),
    ),
  );
}

class ReadingTimeAndNote extends StatelessWidget {
  const ReadingTimeAndNote({
    super.key,
    required this.time,
    required this.onPicked,
    required this.noteController,
    this.errorKey,
  });

  final TimeOfDay time;
  final ValueChanged<TimeOfDay> onPicked;
  final TextEditingController noteController;
  final String? errorKey;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ReadingTimeGroup(time: time, onPicked: onPicked),
      const SizedBox(height: AppSpacing.lg),
      ReadingNoteGroup(controller: noteController),
      if (errorKey != null) ReadingErrorNote(errorKey: errorKey!),
    ],
  );
}

class ReadingErrorNote extends StatelessWidget {
  const ReadingErrorNote({super.key, required this.errorKey});

  final String errorKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.sm),
    child: Text(
      context.tr(errorKey),
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

class ReadingNoteGroup extends StatelessWidget {
  const ReadingNoteGroup({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => InsetGroup(
    children: [
      InsetTextRow(
        label: context.tr('measurements.note'),
        controller: controller,
        onChanged: (_) {},
        maxLength: 250,
      ),
    ],
  );
}

class ReadingConditionsSection extends StatelessWidget {
  const ReadingConditionsSection({
    super.key,
    required this.kind,
    required this.selected,
    required this.otherController,
    required this.maxLength,
    required this.onChanged,
  });

  final MeasurementKind kind;
  final List<String> selected;
  final TextEditingController otherController;
  final int maxLength;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ReadingConditionsGroup(
        kind: kind,
        selected: selected,
        onChanged: onChanged,
      ),
      if (selected.contains('other')) ...[
        const SizedBox(height: AppSpacing.md),
        ReadingOtherCondition(
          controller: otherController,
          maxLength: maxLength,
        ),
      ],
    ],
  );
}

class ReadingOtherCondition extends StatelessWidget {
  const ReadingOtherCondition({
    super.key,
    required this.controller,
    required this.maxLength,
  });

  final TextEditingController controller;
  final int maxLength;

  @override
  Widget build(BuildContext context) => LabeledTextField(
    label: context.tr('measurements.other_condition'),
    helperText: context.tr('measurements.other_condition_hint'),
    controller: controller,
    maxLength: maxLength,
    textInputAction: TextInputAction.done,
    onChanged: (_) {},
  );
}

class ReadingConditionsGroup extends StatelessWidget {
  const ReadingConditionsGroup({
    super.key,
    required this.kind,
    required this.selected,
    required this.onChanged,
  });

  final MeasurementKind kind;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) => InsetGroup(
    header: context.tr('measurements.condition_optional'),
    children: [
      InsetBlock(
        semanticLabel: context.tr('measurements.condition_optional'),
        child: MeasurementConditionChips(
          kind: kind,
          selected: selected,
          caption: context.tr('measurements.conditions_hint'),
          onChanged: onChanged,
        ),
      ),
    ],
  );
}
