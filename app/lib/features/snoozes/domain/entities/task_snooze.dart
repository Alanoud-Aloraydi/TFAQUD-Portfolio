import 'package:equatable/equatable.dart';

enum SnoozedTask { dose, measurement }

// What a snooze needs of a task whichever feature it comes from
class SnoozableTask extends Equatable {
  const SnoozableTask({
    required this.circleId,
    required this.key,
    required this.task,
    required this.subject,
  });

  final String circleId;
  final String key;
  final SnoozedTask task;
  final String subject;

  TaskSnooze until(DateTime at) => TaskSnooze(
    circleId: circleId,
    task: task,
    subject: subject,
    at: at.toUtc(),
  );

  @override
  List<Object?> get props => [circleId, key, task, subject];
}

class TaskSnooze extends Equatable {
  const TaskSnooze({
    required this.circleId,
    required this.task,
    required this.subject,
    required this.at,
  });

  final String circleId;
  final SnoozedTask task;
  final String subject;
  final DateTime at;

  @override
  List<Object?> get props => [circleId, task, subject, at];
}
