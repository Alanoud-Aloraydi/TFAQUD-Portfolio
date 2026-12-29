import 'package:app/features/home/domain/entities/tap_target.dart';
import 'package:app/features/reminders/domain/entities/item_keys.dart';
import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TapTarget', () {
    void leads(
      String payload, {
      bool bell = false,
      String? circleId,
      String? item,
    }) => expect(tapTarget(payload), (
      bell: bell,
      circleId: circleId,
      item: item,
    ));

    test('a reminder leads to «اليوم» of its circle', () {
      leads('${doseReminderPayload}circle-1', circleId: 'circle-1');
    });

    test('the note to open the app leads to «اليوم» with no circle', () {
      leads(keepRemindersPayload);
    });

    test('a push about an invitation or a request leads to the bell', () {
      leads('${pushTapPrefix}invitation', bell: true);
      leads('${pushTapPrefix}circle_request', bell: true);
    });

    test('any other push leads to «اليوم» as it is', () {
      leads('${pushTapPrefix}dose_missed');
    });

    test('a push about a dose leads to it in its circle', () {
      leads(
        '${pushTapPrefix}dose_missed${pushItemSeparator}c-1|s-1|2026-11-5',
        circleId: 'c-1',
        item: 'c-1|s-1|2026-11-5',
      );
    });

    test('a visit reminder leads to that visit', () {
      leads(
        '${appointmentReminderPayload}c-1${appointmentIdMark}v-9',
        circleId: 'c-1',
        item: appointmentItemKey('c-1', 'v-9'),
      );
    });

    test('an answer leads to the bell only when it is a decline', () {
      final String declined = answeredItemKey('r-1');
      leads(
        '${pushTapPrefix}request_answer$pushItemSeparator$declined',
        bell: true,
        item: declined,
      );
      leads('${pushTapPrefix}request_answer');
    });
  });
}
