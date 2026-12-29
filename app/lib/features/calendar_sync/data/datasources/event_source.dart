import 'package:app/features/calendar_sync/data/datasources/desired_event.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';

/// The events of one category
abstract interface class EventSource {
  CalendarSyncCategory get category;

  /// Null when the category could not be read
  Future<DesiredEvents?> read(ReminderCircle circle, DateTime now);
}
