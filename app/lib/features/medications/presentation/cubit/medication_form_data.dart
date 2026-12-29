import 'package:app/core/constants/plan_limits.dart';
import 'package:app/core/utils/arabic_digits.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:app/features/medications/presentation/cubit/medication_schedule_form_data.dart';
import 'package:app/features/medications/presentation/cubit/schedule_form_defaults.dart';
import 'package:flutter/material.dart';

export 'package:app/features/medications/presentation/cubit/medication_schedule_form_data.dart';

/// What the medication form holds and the rules it is checked by
class MedicationFormData extends ChangeNotifier {
  MedicationFormData(MedicationPlan? plan, {required DateTime today})
    : this._(plan?.pendingVersion ?? plan?.version, today);

  MedicationFormData._(MedicationVersion? version, DateTime today)
    : isNew = version == null,
      name = TextEditingController(text: version?.name),
      strength = TextEditingController(
        text: version == null ? null : formNumberText(version.strengthValue),
      ),
      strengthUnit = version?.strengthUnit ?? StrengthUnit.milligram,
      reason = TextEditingController(text: version?.reason),
      instructions = TextEditingController(text: version?.instructions),
      form = version?.dosageForm ?? DosageForm.tablet,
      missedAfterMinutes =
          version?.missedAfterMinutes ?? PlanLimits.defaultMissedAfterMinutes,
      startsOn = version?.startsOn ?? today,
      endsOn = version?.endsOn,
      effectiveFromOn = version == null ? null : today,
      schedules = version == null
          ? <ScheduleFormData>[]
          : version.schedules.map(scheduleFormOf).toList();

  final TextEditingController name;
  final TextEditingController strength;
  StrengthUnit strengthUnit;
  final TextEditingController reason;
  final TextEditingController instructions;

  bool otherInstructions = false;
  final FocusNode nameFocus = FocusNode();
  final FocusNode strengthFocus = FocusNode();
  final FocusNode periodFocus = FocusNode();
  final FocusNode missedAfterFocus = FocusNode();
  DosageForm form;
  int? missedAfterMinutes;
  DateTime startsOn;
  DateTime? endsOn;
  DateTime? effectiveFromOn;
  final List<ScheduleFormData> schedules;
  final bool isNew;
  bool dirty = false;
  String? errorKey;
  MedicationFormIssue? issue;

  void changed() {
    dirty = true;
    errorKey = null;
    issue = null;
    notifyListeners();
  }

  void refuse(String? key) {
    errorKey = key;
    notifyListeners();
  }

  // An edit that touched nothing here has nothing to check
  bool isReady(DateTime today) {
    issue = null;
    errorKey = null;
    if (isNew && startsOn.isBefore(today)) {
      errorKey = 'medications.start_in_past';
    } else if (isNew || dirty) {
      issue = firstIssue();
    }
    notifyListeners();
    return issue == null && errorKey == null;
  }

  @override
  void dispose() {
    name.dispose();
    strength.dispose();
    reason.dispose();
    instructions.dispose();
    nameFocus.dispose();
    strengthFocus.dispose();
    periodFocus.dispose();
    missedAfterFocus.dispose();
    for (final schedule in schedules) {
      schedule.dispose();
    }
    super.dispose();
  }
}

extension MedicationFormSchedules on MedicationFormData {
  void addSchedule() {
    final previousUnit = schedules.isEmpty ? null : schedules.last.doseUnit;
    final unit = form.doseUnits.contains(previousUnit)
        ? previousUnit!
        : form.defaultDoseUnit;
    schedules.add(newScheduleForm(doseUnit: unit));
  }

  void removeSchedule(int index) => schedules.removeAt(index).dispose();
}

class MedicationFormIssue {
  const MedicationFormIssue(this.field, {this.scheduleIndex});

  final MedicationFormField field;
  final int? scheduleIndex;
}

extension MedicationFormValidation on MedicationFormData {
  MedicationFormIssue? firstIssue() {
    if (name.text.trim().isEmpty) {
      return const MedicationFormIssue(MedicationFormField.name);
    }
    final strengthText = ArabicDigits.toWesternDecimal(strength.text.trim());
    final strengthValue = isDecimalText(strengthText)
        ? double.tryParse(strengthText)
        : null;
    if (strengthValue == null || strengthValue <= 0) {
      return const MedicationFormIssue(MedicationFormField.strength);
    }
    if ((endsOn != null && endsOn!.isBefore(startsOn)) ||
        (endsOn != null &&
            effectiveFromOn != null &&
            endsOn!.isBefore(effectiveFromOn!))) {
      return const MedicationFormIssue(MedicationFormField.period);
    }
    for (var index = 0; index < schedules.length; index++) {
      final schedule = schedules[index];
      final doseText = ArabicDigits.toWesternDecimal(
        schedule.doseController.text.trim(),
      );
      final dose = isDecimalText(doseText) ? double.tryParse(doseText) : null;
      if (dose == null || dose <= 0) {
        return MedicationFormIssue(
          MedicationFormField.dose,
          scheduleIndex: index,
        );
      }
      if (!schedule.hasDays) {
        return MedicationFormIssue(
          MedicationFormField.weekdays,
          scheduleIndex: index,
        );
      }
    }
    if (!PlanLimits.isValidMissedAfter(missedAfterMinutes)) {
      return const MedicationFormIssue(MedicationFormField.missedAfter);
    }
    return null;
  }
}

extension MedicationFormDraft on MedicationFormData {
  MedicationPlanDraft? toDraft() {
    if (firstIssue() != null) return null;
    final strengthText = ArabicDigits.toWesternDecimal(strength.text.trim());
    return MedicationPlanDraft(
      name: name.text.trim(),
      strengthValue: double.parse(strengthText),
      strengthUnit: strengthUnit,
      dosageForm: form,
      reason: optionalText(reason.text),
      instructions: optionalText(instructions.text),
      missedAfterMinutes: missedAfterMinutes!,
      startsOn: startsOn,
      endsOn: endsOn,
      effectiveFromOn: effectiveFromOn,
      schedules: <MedicationScheduleDraft>[
        for (final item in schedules) _scheduleDraft(item),
      ],
    );
  }

  MedicationScheduleDraft _scheduleDraft(ScheduleFormData item) {
    final doseText = ArabicDigits.toWesternDecimal(
      item.doseController.text.trim(),
    );
    return MedicationScheduleDraft(
      time: formTimeText(item.time),
      doseValue: double.parse(doseText),
      doseUnit: item.doseUnit,
      repeat: item.repeat,
      weekdays: item.repeat == ScheduleRepeat.weekly
          ? (item.weekdays.toList()..sort())
          : const <int>[],
      intervalDays: item.repeat == ScheduleRepeat.interval
          ? item.intervalDays
          : null,
      instructions: optionalText(item.instructionsController.text),
    );
  }
}
