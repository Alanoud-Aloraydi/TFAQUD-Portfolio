const Duration maxSnooze = Duration(hours: 12);

const int snoozeStepMinutes = 5;

Duration snoozeLimit({
  required DateTime now,
  required DateTime dose,
  DateTime? nextDose,
}) {
  Duration room = maxSnooze;
  if (nextDose != null && nextDose.isAfter(dose)) {
    final DateTime halfway = dose.add(nextDose.difference(dose) ~/ 2);
    final Duration untilHalfway = halfway.difference(now);
    if (untilHalfway < room) room = untilHalfway;
  }
  if (room.isNegative) return Duration.zero;
  final int steps = room.inMinutes ~/ snoozeStepMinutes;
  return Duration(minutes: steps * snoozeStepMinutes);
}
