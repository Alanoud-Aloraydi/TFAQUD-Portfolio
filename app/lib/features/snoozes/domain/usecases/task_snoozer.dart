import 'package:app/core/utils/watched.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';

abstract interface class TaskSnoozer {
  // By the key of the task
  Watched<Map<String, TaskSnooze>> get snoozes;

  // Both modes ask before the time is chosen and say why when it cannot
  Future<bool> canRemindLater();

  // Whether to offer once to let the reminder come at its exact minute
  Future<bool> offerOnTime();

  Future<void> allowOnTime();

  // False when the reminders are off or the phone refuses them
  Future<bool> snooze(SnoozableTask task, Duration after);
}
