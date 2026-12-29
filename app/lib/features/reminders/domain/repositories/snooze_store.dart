import 'package:app/features/snoozes/domain/entities/task_snooze.dart';

// A snooze with the number of the notification that speaks for it
typedef SnoozeSlot = ({TaskSnooze snooze, int slot});

abstract interface class SnoozeStore {
  Future<Map<String, SnoozeSlot>> read();

  Future<void> write(Map<String, SnoozeSlot> entries);
}
