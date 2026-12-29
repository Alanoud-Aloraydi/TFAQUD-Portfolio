import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:app/features/reminders/presentation/widgets/notifications_card.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_notifications_card.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/phone_fakes.dart';
import '../support/widget_harness.dart';

void main() {
  late FakeDoseReminders reminders;

  setUpAll(initTestLocalization);

  setUp(() => reminders = FakeDoseReminders());

  Finder onTimeRow() => find.text('reminders.on_time_row'.tr());

  for (final (String mode, Widget card) in <(String, Widget)>[
    ('detailed', const NotificationsCard()),
    ('simplified', const SimplifiedNotificationsCard()),
  ]) {
    Future<void> open(
      WidgetTester tester, {
      required AppPermission allowed,
      required bool onTime,
    }) async {
      reminders.allowed.value = allowed;
      reminders.onTime.value = onTime;
      await pumpArabic(
        tester,
        home: BlocProvider<RemindersCubit>(
          create: (_) => RemindersCubit(reminders),
          child: Scaffold(body: SingleChildScrollView(child: card)),
        ),
      );
    }

    group('The $mode notifications card', () {
      testWidgets('offers the exact minute when the phone may be late', (
        WidgetTester tester,
      ) async {
        await open(tester, allowed: AppPermission.granted, onTime: false);

        expect(onTimeRow(), findsOneWidget);
        await tester.tap(
          find
              .byWidgetPredicate((w) => w is Switch || w is CupertinoSwitch)
              .last,
        );
        await tester.pumpAndSettle();
        expect(reminders.phone.onTimeRequests, 1);

        reminders.onTime.value = true;
        await tester.pumpAndSettle();
        expect(onTimeRow(), findsNothing);
      });

      testWidgets('says nothing of it when reminders come on time', (
        WidgetTester tester,
      ) async {
        await open(tester, allowed: AppPermission.granted, onTime: true);

        expect(onTimeRow(), findsNothing);
      });

      testWidgets('asks for the notifications first when they are off', (
        WidgetTester tester,
      ) async {
        await open(tester, allowed: AppPermission.denied, onTime: false);

        expect(onTimeRow(), findsNothing);
      });
    });
  }
}
