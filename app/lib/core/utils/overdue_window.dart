import 'package:app/core/utils/schedule_day.dart';

const int overdueDays = 2;

DateTime overdueStart(DateTime today) =>
    addDays(scheduleDay(today), -overdueDays);
