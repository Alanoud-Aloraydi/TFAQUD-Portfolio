import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';
import 'package:app/features/simplified_mode/domain/entities/reminder_payload.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReminderRequest', () {
    test('each reminder opens the task of its kind', () {
      expect(
        reminderRequest('${doseReminderPayload}c-1')?.kind,
        TodayTaskKind.medication,
      );
      expect(
        reminderRequest('${measurementReminderPayload}c-1')?.kind,
        TodayTaskKind.measurement,
      );
    });

    test('a push about a missed task opens that one', () {
      final ReminderRequest? request = reminderRequest(
        '${pushTapPrefix}dose_missed${pushItemSeparator}c-1|s-1|2026-11-5',
      );

      expect(request?.kind, TodayTaskKind.medication);
      expect(request?.taskKey, 'c-1|s-1|2026-11-5');
    });

    test('the note that opens the app opens no task', () {
      expect(reminderRequest(keepRemindersPayload), isNull);
    });
  });
}
