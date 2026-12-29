bool isRecordableNow(DateTime scheduledAt, DateTime now) =>
    !now.isBefore(scheduledAt.subtract(const Duration(hours: 1)));

bool canRecordOccurrence({
  required bool resolved,
  required DateTime scheduledAt,
  required DateTime now,
}) => !resolved && isRecordableNow(scheduledAt, now);
