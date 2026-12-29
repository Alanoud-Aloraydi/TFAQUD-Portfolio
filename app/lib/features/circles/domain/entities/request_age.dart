import 'package:app/core/utils/patient_clock.dart';

abstract class RequestAge {
  RequestAge._();

  static int? days(DateTime? sentAt, PatientClock clock) {
    if (sentAt == null) return null;
    final DateTime sentDay = clock.today(sentAt);
    final DateTime today = clock.today();
    final int days = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(sentDay.year, sentDay.month, sentDay.day)).inDays;
    return days < 0 ? 0 : days;
  }
}
