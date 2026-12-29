import 'package:equatable/equatable.dart';

class SnoozeShare extends Equatable {
  const SnoozeShare({
    required this.circleId,
    required this.task,
    required this.taskId,
    required this.scheduledOn,
    required this.minutes,
    this.time,
  });

  final String circleId;

  final String task;

  final String taskId;

  final String scheduledOn;

  final String? time;
  final int minutes;

  @override
  List<Object?> get props => [
    circleId,
    task,
    taskId,
    scheduledOn,
    time,
    minutes,
  ];
}

SnoozeShare? snoozeShareOf(String key, Duration after) {
  final List<String> parts = key.split('|');
  final int minutes = after.inMinutes.clamp(1, 720);
  if (parts.length == 3) {
    final String? day = _isoDay(parts[2]);
    if (day == null) return null;
    return SnoozeShare(
      circleId: parts[0],
      task: 'dose',
      taskId: parts[1],
      scheduledOn: day,
      minutes: minutes,
    );
  }
  if (parts.length == 5 && parts[1] == 'measurement') {
    final String? day = _isoDay(parts[4]);
    if (day == null) return null;
    return SnoozeShare(
      circleId: parts[0],
      task: 'measurement',
      taskId: parts[2],
      scheduledOn: day,
      time: parts[3],
      minutes: minutes,
    );
  }
  return null;
}

String? _isoDay(String value) {
  final List<String> parts = value.split('-');
  if (parts.length != 3) return null;
  final List<int?> numbers = parts.map(int.tryParse).toList();
  if (numbers.contains(null)) return null;
  return '${numbers[0]}-'
      '${numbers[1].toString().padLeft(2, '0')}-'
      '${numbers[2].toString().padLeft(2, '0')}';
}
