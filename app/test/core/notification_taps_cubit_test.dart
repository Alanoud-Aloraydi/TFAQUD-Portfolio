import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';
import 'package:app/features/reminders/presentation/cubit/notification_taps_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/phone_fakes.dart';

const String _tap = '${doseReminderPayload}circle-1';
const String _snooze = '$snoozeTapPrefix${doseSnoozePayload}circle-1';

void main() {
  group('NotificationTapsCubit', () {
    late FakeDoseReminders reminders;
    late NotificationTapsCubit cubit;
    late List<String> seen;

    NotificationTapsCubit create() {
      cubit = NotificationTapsCubit(reminders);
      cubit.stream.listen(
        (NotificationTap? tap) => seen.add(switch (tap) {
          TapToOpen(:final String payload) => payload,
          TapSnoozed() => 'snoozed',
          null => 'none',
        }),
      );
      return cubit;
    }

    setUp(() {
      reminders = FakeDoseReminders();
      seen = <String>[];
    });

    tearDown(() => cubit.close());

    test('a tap opens at once while the page is ready', () async {
      create().setReady(true);

      reminders.phone.tapController.add(_tap);
      await pumpEventQueue();

      expect(seen, <String>[_tap]);
    });

    test(
      'a tap before the page is ready waits for it then opens once',
      () async {
        create();
        reminders.phone.tapController.add(_tap);
        await pumpEventQueue();
        expect(seen, isEmpty);

        cubit
          ..setReady(true)
          ..setReady(true);
        await pumpEventQueue();

        expect(seen, <String>[_tap]);
      },
    );

    test('the tap that opened the app waits for the page too', () async {
      reminders.phone.launchTap = _tap;
      create();
      await pumpEventQueue();
      expect(seen, isEmpty);

      cubit.setReady(true);
      await pumpEventQueue();

      expect(seen, <String>[_tap]);
    });

    test('the same tap twice opens twice', () async {
      create().setReady(true);

      reminders.phone.tapController
        ..add(_tap)
        ..add(_tap);
      await pumpEventQueue();

      expect(seen, <String>[_tap, _tap]);
    });

    test('«ذكّرني لاحقًا» puts it off and says so and opens nothing', () async {
      create();

      reminders.phone.tapController.add(_snooze);
      await pumpEventQueue();
      cubit.setReady(true);
      await pumpEventQueue();

      expect(reminders.snoozed, <String>[_snooze]);
      expect(seen, <String>['snoozed']);
    });

    test('a snooze that did not happen says nothing', () async {
      reminders.result = false;
      create();

      reminders.phone.tapController.add(_snooze);
      await pumpEventQueue();

      expect(seen, isEmpty);
    });

    test('nothing opens once the page is gone', () async {
      await create().close();

      reminders.phone.tapController.add(_tap);
      await pumpEventQueue();

      expect(seen, isEmpty);
    });
  });
}
