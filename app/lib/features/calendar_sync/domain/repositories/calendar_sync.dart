import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';

enum CalendarSyncCategory { doses, measurements, appointments }

abstract interface class CalendarSync {
  Future<void> sync(List<ReminderCircle> circles);

  Future<void> refresh();

  Future<void> clear();

  Future<AppPermission> permission();

  Future<AppPermission> requestPermission();

  Future<bool> isEnabled(String circleId, CalendarSyncCategory category);

  Future<void> setEnabled(
    String circleId,
    CalendarSyncCategory category,
    bool value,
  );

  Future<bool> isCircleEnabled(String circleId);

  Future<void> setCircleEnabled(String circleId, bool value);
}
