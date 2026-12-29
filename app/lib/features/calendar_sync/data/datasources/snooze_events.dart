import 'package:app/core/utils/watched.dart';
import 'package:app/features/calendar_sync/data/calendar_event_texts.dart';
import 'package:app/features/calendar_sync/data/datasources/desired_event.dart';
import 'package:app/features/calendar_sync/data/datasources/event_keys.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';

class SnoozeEvents {
  const SnoozeEvents(this._snoozes, this._texts);

  final Watched<Map<String, TaskSnooze>>? _snoozes;
  final CalendarEventTexts _texts;

  DesiredEvents of(List<ReminderCircle> circles, Set<String> selections) {
    final DesiredEvents desired = <String, DesiredEvent>{};
    for (final MapEntry<String, TaskSnooze> entry
        in (_snoozes?.value ?? const <String, TaskSnooze>{}).entries) {
      final TaskSnooze snooze = entry.value;
      final ReminderCircle? circle = circles
          .where((ReminderCircle item) => item.id == snooze.circleId)
          .firstOrNull;
      final CalendarSyncCategory category = switch (snooze.task) {
        SnoozedTask.dose => CalendarSyncCategory.doses,
        SnoozedTask.measurement => CalendarSyncCategory.measurements,
      };
      if (circle == null ||
          !selections.contains(selectionKey(circle.id, category))) {
        continue;
      }
      final String? title = _titleOf(snooze);
      if (title == null) continue;
      final DateTime start = snooze.at.toLocal();
      // The moment is in the key so a task put off again moves its event
      desired[eventKey(
        circle.id,
        category,
        '$snoozePart:${snooze.at.millisecondsSinceEpoch}:${entry.key}',
      )] = DesiredEvent(
        title: title,
        note: snooze.task == SnoozedTask.dose ? _texts.doseNote() : null,
        zone: circle.timeZone,
        start: start,
        end: start.add(const Duration(minutes: 15)),
        reminders: const <Duration>[Duration.zero],
      );
    }
    return desired;
  }

  String? _titleOf(TaskSnooze snooze) => switch (snooze.task) {
    SnoozedTask.dose => _texts.dose(snooze.circleId, snooze.subject),
    SnoozedTask.measurement => switch (MeasurementKind.values
        .where((MeasurementKind kind) => kind.name == snooze.subject)
        .firstOrNull) {
      final MeasurementKind kind => _texts.measurement(snooze.circleId, kind),
      null => null,
    },
  };
}
