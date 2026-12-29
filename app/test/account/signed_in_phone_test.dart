import 'package:app/features/account/domain/usecases/signed_in_phone.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/push/domain/usecases/push_registration.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/home_fakes.dart';
import '../support/phone_fakes.dart';

const CareCircleSummary _london = CareCircleSummary(
  id: 'one',
  name: 'One',
  timeZone: 'Europe/London',
);
const CareCircleSummary _riyadh = CareCircleSummary(id: 'two', name: 'Two');

void main() {
  group('SignedInPhone', () {
    late HomeFakeRepository names;
    late FakeDoseReminders reminders;
    late FakeCalendarSync calendar;
    late FakeRemotePush remote;
    late FakePushSubscriptions server;
    late FakePhotoCache photos;
    late SignedInPhone phone;

    setUp(() {
      names = HomeFakeRepository();
      reminders = FakeDoseReminders();
      calendar = FakeCalendarSync();
      remote = FakeRemotePush();
      server = FakePushSubscriptions();
      photos = FakePhotoCache();
      phone = SignedInPhone(
        MyCirclesUseCase(names),
        reminders,
        calendar,
        PushRegistration(
          FakePhoneNotifications(),
          remote: remote,
          subscriptions: server,
        ),
        photos,
      );
    });

    test('sets the phone once per list of circles with each zone', () async {
      await phone.keep('acc-1', const <CareCircleSummary>[_london]);
      await phone.keep('acc-1', const <CareCircleSummary>[_london]);
      await phone.keep('acc-1', const <CareCircleSummary>[_london, _riyadh]);

      expect(reminders.synced, hasLength(2));
      expect(calendar.synced, hasLength(2));
      expect(reminders.synced.first.single.timeZone, 'Europe/London');
      expect(reminders.synced.first.single.viewerId, 'acc-1');
    });

    test('ties the pushes to the account once', () async {
      await phone.keep('acc-1', const <CareCircleSummary>[_london]);
      await phone.keep('acc-1', const <CareCircleSummary>[_riyadh]);

      expect(remote.signIns, <String>['acc-1']);
    });

    test('a refresh asks the reminders and the calendar again', () async {
      await phone.refresh();

      expect(reminders.refreshes, 1);
      expect(calendar.refreshes, 1);
    });

    test(
      'the next person on the phone finds nothing of the last one',
      () async {
        await phone.forget();

        expect(reminders.clears, 1);
        expect(calendar.clears, 1);
        expect(remote.signOuts, 1);
        expect(names.forgotten, 1);
        expect(photos.forgotten, 1);
      },
    );

    test('no subscription is sent for the sign in that ended', () async {
      await phone.keep('acc-1', const <CareCircleSummary>[_london]);
      await phone.forget();

      remote.register('sub-1');
      await Future<void>.delayed(Duration.zero);

      expect(server.sent, isEmpty);
      expect(remote.observers, isEmpty);
    });
  });
}
