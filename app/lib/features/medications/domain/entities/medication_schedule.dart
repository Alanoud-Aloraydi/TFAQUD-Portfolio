import 'package:app/features/medications/domain/entities/dosage_form.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/entities/schedule_repeat.dart';
import 'package:equatable/equatable.dart';

export 'package:app/features/medications/domain/entities/dosage_form.dart';
export 'package:app/features/medications/domain/entities/dose_occurrence.dart';
export 'package:app/features/medications/domain/entities/medication_schedule_draft.dart';
export 'package:app/features/medications/domain/entities/schedule_repeat.dart';

const int maxIntervalDays = 90;

class MedicationSchedule extends Equatable {
  MedicationSchedule({
    required this.id,
    required this.time,
    required this.doseValue,
    required this.doseUnit,
    required List<int> weekdays,
    this.instructions,
    this.repeat = ScheduleRepeat.weekly,
    List<int> monthDays = const <int>[],
    this.intervalDays,
  }) : weekdays = List.unmodifiable(weekdays),
       monthDays = List.unmodifiable(monthDays);

  final String id;
  final String time;
  final double doseValue;
  final DoseUnit doseUnit;

  final List<int> weekdays;
  final String? instructions;
  final ScheduleRepeat repeat;

  final List<int> monthDays;

  final int? intervalDays;

  @override
  List<Object?> get props => [
    id,
    time,
    doseValue,
    doseUnit,
    weekdays,
    instructions,
    repeat,
    monthDays,
    intervalDays,
  ];
}

enum StrengthUnit {
  milligram('mg'),
  microgram('mcg'),
  milligramPerMilliliter('mg/mL'),
  milligramPerFiveMilliliters('mg/5mL'),
  microgramPerDose('mcg/dose'),
  unitPerMilliliter('unit/mL'),
  percent('%');

  const StrengthUnit(this.symbol);

  final String symbol;
}

extension DosageFormUnit on DosageForm {
  List<DoseUnit> get doseUnits => switch (this) {
    DosageForm.tablet => const [DoseUnit.tablet],
    DosageForm.capsule => const [DoseUnit.capsule],
    DosageForm.liquid => const [DoseUnit.milliliter],
    DosageForm.drops => const [DoseUnit.drop],
    DosageForm.inhaler => const [DoseUnit.puff],
    DosageForm.nebulizer => const [DoseUnit.milliliter],
    DosageForm.injection => const [DoseUnit.milliliter, DoseUnit.unit],
  };

  DoseUnit get defaultDoseUnit => doseUnits.first;
}
