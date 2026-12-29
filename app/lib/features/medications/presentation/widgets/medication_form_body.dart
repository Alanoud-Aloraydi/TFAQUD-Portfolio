import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/localization/care_voice.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/feedback/error_toast.dart';
import 'package:app/core/widgets/layout/inset_group.dart';
import 'package:app/core/widgets/layout/inset_row.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:app/features/medications/presentation/cubit/medication_form_data.dart';
import 'package:app/features/medications/presentation/widgets/medication_date_row.dart';
import 'package:app/features/medications/presentation/widgets/medication_effective_chips.dart';
import 'package:app/features/medications/presentation/widgets/medication_form_medicine.dart';
import 'package:app/features/medications/presentation/widgets/medication_instructions_group.dart';
import 'package:app/features/medications/presentation/widgets/medication_period_fields.dart';
import 'package:app/features/medications/presentation/widgets/medication_schedule_editor.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class MedicationFormBody extends StatelessWidget {
  const MedicationFormBody({
    super.key,
    required this.data,
    required this.circleId,
    required this.planId,
  });

  final MedicationFormData data;
  final String circleId;
  final String? planId;

  @override
  Widget build(BuildContext context) {
    final bool startInPast = data.errorKey == 'medications.start_in_past';
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MedicationFormMedicine(
            data: data,
            circleId: circleId,
            planId: planId,
          ),
          const SizedBox(height: AppSpacing.xl),
          MedicationSchedulesGroup(data: data),
          if (!data.isNew && data.dirty) ...[
            const SizedBox(height: AppSpacing.xl),
            MedicationEffectiveDateGroup(
              data: data,
              circleId: circleId,
              onChanged: data.changed,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          MedicationInstructionsGroup(
            data: data,
            issue: data.issue,
            onChanged: data.changed,
          ),
          const SizedBox(height: AppSpacing.xl),
          MedicationPeriodFields(
            data: data,
            issue: data.issue,
            onChanged: data.changed,
            startError: startInPast ? data.errorKey : null,
          ),
          MedicationFormFooter(errorKey: startInPast ? null : data.errorKey),
        ],
      ),
    );
  }
}

class MedicationFormFooter extends StatelessWidget {
  const MedicationFormFooter({super.key, this.errorKey});

  final String? errorKey;

  @override
  Widget build(BuildContext context) => ErrorToast(
    errorKey: errorKey,
    child: const SizedBox(height: AppSpacing.xl),
  );
}

class MedicationEffectiveDateGroup extends StatelessWidget {
  const MedicationEffectiveDateGroup({
    super.key,
    required this.data,
    required this.onChanged,
    this.circleId,
  });

  final MedicationFormData data;
  final VoidCallback onChanged;

  final String? circleId;

  @override
  Widget build(BuildContext context) {
    final today = PatientClockScope.of(context).today();
    final selected = data.effectiveFromOn ?? today;
    final isNow = DateUtils.isSameDay(selected, today);
    return InsetGroup(
      header: context.tr('medications.effective_question'),
      footer: CareVoice.tr(context, circleId, 'medications.effective_hint'),
      children: <Widget>[
        MedicationEffectiveChips(
          data: data,
          onChanged: onChanged,
          today: today,
          selected: selected,
          isNow: isNow,
        ),
        if (!isNow)
          MedicationDateRow(
            label: context.tr('medications.effective_from'),
            value: selected,
            firstDate: today,
            onChanged: (DateTime? date) {
              if (date == null) return;
              data.effectiveFromOn = date;
              onChanged();
            },
          ),
      ],
    );
  }
}

class MedicationSchedulesGroup extends StatelessWidget {
  const MedicationSchedulesGroup({super.key, required this.data});

  final MedicationFormData data;

  @override
  Widget build(BuildContext context) {
    return InsetGroup(
      header: context.tr('medications.dose_schedules'),
      footer: data.schedules.isEmpty
          ? context.tr('medications.no_schedules_hint')
          : null,
      children: [
        ...medicationScheduleList(data),
        InsetRow(
          label: context.tr('medications.add_schedule'),
          leading: const Icon(ActionIcons.plusCircle),
          onTap: () {
            data.addSchedule();
            data.changed();
          },
        ),
      ],
    );
  }
}

List<Widget> medicationScheduleList(MedicationFormData data) => <Widget>[
  for (var index = 0; index < data.schedules.length; index++)
    MedicationScheduleEditor(
      index: index,
      data: data.schedules[index],
      units: data.form.doseUnits,
      issue: data.issue?.scheduleIndex == index ? data.issue : null,
      startsOn: data.startsOn,
      onChanged: data.changed,
      onRemove: () {
        data.removeSchedule(index);
        data.changed();
      },
    ),
];
