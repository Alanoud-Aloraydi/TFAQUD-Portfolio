import 'package:app/core/utils/schedule_day.dart';

typedef DoseWindow = ({DateTime start, DateTime end});

class EarlierDoses {
  const EarlierDoses();

  // The month before what is shown and never past the earliest day with a plan
  DoseWindow? before(DateTime shownFrom, DateTime earliest) {
    if (!earliest.isBefore(shownFrom)) return null;
    // Calendar days since a 24-hour step can stay on one day when the zone changes
    final candidate = addDays(shownFrom, -32);
    return (
      start: candidate.isBefore(earliest) ? earliest : candidate,
      end: addDays(shownFrom, -1),
    );
  }
}
