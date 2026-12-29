import 'package:app/features/medications/data/models/medication_names.dart';
import 'package:app/features/medications/domain/entities/medication_schedule_draft.dart';
import 'package:app/features/medications/domain/entities/schedule_repeat.dart';

extension MedicationScheduleDraftJson on MedicationScheduleDraft {
  Map<String, Object?> toJson() => {
    'time_of_day': time,
    'dose_value': doseValue,
    'dose_unit': doseUnit.unitName,
    ...switch (repeat) {
      ScheduleRepeat.weekly => <String, Object?>{'weekdays': weekdays},
      ScheduleRepeat.monthly => <String, Object?>{
        'repeat': repeat.name,
        'weekdays': const <int>[],
        'month_days': monthDays,
      },
      ScheduleRepeat.interval => <String, Object?>{
        'repeat': repeat.name,
        'weekdays': const <int>[],
        'interval_days': intervalDays,
      },
    },
    'instructions': instructions,
  };
}
