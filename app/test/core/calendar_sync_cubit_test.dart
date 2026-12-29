import 'package:app/features/calendar_sync/domain/usecases/calendar_choices.dart';
import 'package:app/features/calendar_sync/presentation/cubit/calendar_sync_cubit.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/phone_fakes.dart';

void main() {
  group('CalendarSyncCubit', () {
    late FakeCalendarSync calendar;
    late CalendarSyncCubit cubit;

    setUp(() {
      calendar = FakeCalendarSync();
      cubit = CalendarSyncCubit(CalendarChoices(calendar), const <String>[
        'c-1',
        'c-2',
      ]);
    });

    tearDown(() => cubit.close());

    test('a tap before the choice is read does nothing', () async {
      await cubit.turnOn(() async => true);

      expect(cubit.state, isNull);
      expect(calendar.requests, 0);
    });

    test('agreeing puts every circle on the calendar', () async {
      await cubit.load();
      await cubit.turnOn(() async => true);

      expect(cubit.state!.chosen, isTrue);
      expect(await calendar.isCircleEnabled('c-1'), isTrue);
      expect(await calendar.isCircleEnabled('c-2'), isTrue);
    });

    test('the phone is not asked when the person says no', () async {
      await cubit.load();
      await cubit.turnOn(() async => false);

      expect(cubit.state!.chosen, isFalse);
      expect(calendar.requests, 0);
    });

    test('a phone that refuses leaves the switch off', () async {
      calendar.grantOnRequest = AppPermission.denied;
      await cubit.load();
      await cubit.turnOn(() async => true);

      expect(cubit.state!.access, AppPermission.denied);
      expect(cubit.state!.chosen, isFalse);
      expect(await calendar.isCircleEnabled('c-1'), isFalse);
    });

    test('turning it off takes every circle away', () async {
      await cubit.load();
      await cubit.turnOn(() async => true);
      await cubit.turnOff();

      expect(cubit.state!.chosen, isFalse);
      expect(await calendar.isCircleEnabled('c-1'), isFalse);
      expect(await calendar.isCircleEnabled('c-2'), isFalse);
    });
  });
}
