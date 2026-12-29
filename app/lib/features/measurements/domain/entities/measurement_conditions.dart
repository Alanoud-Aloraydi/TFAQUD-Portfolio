import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';

abstract final class MeasurementConditions {
  static const List<String> mealStates = <String>[
    'fasting',
    'before_meal',
    'after_meal',
    'bedtime',
  ];

  static List<String> offered(MeasurementKind kind) => switch (kind) {
    MeasurementKind.glucose => const <String>[
      'fasting',
      'before_meal',
      'after_meal',
      'other',
    ],
    MeasurementKind.bp => const <String>[
      'before_medicine',
      'after_medicine',
      'morning',
      'exertion',
      'stress',
      'other',
    ],
  };

  static List<String> planStates(MeasurementKind kind) => switch (kind) {
    MeasurementKind.glucose => const <String>[
      'fasting',
      'before_meal',
      'after_meal',
    ],
    MeasurementKind.bp => const <String>[
      'before_medicine',
      'after_medicine',
      'morning',
    ],
  };

  static List<String> toggle(List<String> selected, String code) {
    if (selected.contains(code)) {
      return <String>[
        for (final String item in selected)
          if (item != code) item,
      ];
    }
    final bool meal = mealStates.contains(code);
    return <String>[
      for (final String item in selected)
        if (!(meal && mealStates.contains(item))) item,
      code,
    ];
  }
}

List<MeasurementOccurrence> linkNextTasks(List<MeasurementOccurrence> tasks) {
  DateTime at(MeasurementOccurrence task) =>
      wallClockAt(task.scheduledOn, task.time);
  return <MeasurementOccurrence>[
    for (final MeasurementOccurrence task in tasks)
      task.withNextAt(
        tasks
            .where(
              (other) => other.kind == task.kind && at(other).isAfter(at(task)),
            )
            .map(at)
            .fold<DateTime?>(
              null,
              (DateTime? first, DateTime moment) =>
                  first == null || moment.isBefore(first) ? moment : first,
            ),
      ),
  ];
}
