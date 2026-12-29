import 'package:app/features/snoozes/domain/entities/snooze_share.dart';

extension SnoozeShareJson on SnoozeShare {
  Map<String, Object> toJson() => <String, Object>{
    'task': task,
    'task_id': taskId,
    'scheduled_on': scheduledOn,
    'time_of_day': ?time,
    'minutes': minutes,
  };
}
