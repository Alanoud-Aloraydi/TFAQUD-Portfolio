import 'package:app/features/medications/presentation/cubit/dose_number.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:flutter/material.dart';
import 'package:app/core/utils/latest_moment.dart';
import 'package:app/features/medications/domain/entities/extra_dose.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/medications/presentation/cubit/medication_schedule_form_data.dart';
import 'package:app/features/medications/presentation/cubit/schedule_form_defaults.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';

/// What the extra dose form holds and the rules it is checked by
class ExtraDoseFormData extends ChangeNotifier {
  ExtraDoseFormData(List<MedicationPlan> plans)
    : _plan = plans.length == 1 ? plans.single : null {
    dose = newScheduleForm(doseUnit: _unitOf(_plan));
  }

  MedicationPlan? _plan;
  late final ScheduleFormData dose;
  TimeOfDay? _picked;
  bool _checked = false;

  MedicationPlan? get plan => _plan;

  bool get doseMissing => _checked && _doseValue == null;

  bool get planMissing => _checked && _plan == null;

  static DoseUnit _unitOf(MedicationPlan? plan) =>
      plan?.version.dosageForm.defaultDoseUnit ?? DoseUnit.tablet;

  double? get _doseValue {
    final double? value = typedDose(dose.doseController.text);
    return value == null || value <= 0 || value > maxDose ? null : value;
  }

  TimeOfDay timeAt(PatientClock clock) =>
      _picked ?? TimeOfDay.fromDateTime(clock.now());

  void choose(MedicationPlan plan) {
    _plan = plan;
    dose.doseUnit = _unitOf(plan);
    notifyListeners();
  }

  void doseChanged() => notifyListeners();

  void pickTime(TimeOfDay value) {
    _picked = value;
    notifyListeners();
  }

  // Null while an answer is missing
  ExtraDoseDraft? draft(PatientClock clock) {
    _checked = true;
    notifyListeners();
    final MedicationPlan? plan = _plan;
    final double? value = _doseValue;
    if (plan == null || value == null) return null;
    final TimeOfDay time = timeAt(clock);
    return ExtraDoseDraft(
      planId: plan.id,
      takenAt: latestReadingMoment(clock, '${time.hour}:${time.minute}'),
      doseValue: value,
      doseUnit: dose.doseUnit,
    );
  }

  @override
  void dispose() {
    dose.dispose();
    super.dispose();
  }
}
