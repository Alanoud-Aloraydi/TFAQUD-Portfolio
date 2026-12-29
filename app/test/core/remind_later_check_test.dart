import 'dart:async';

import 'package:app/features/snoozes/presentation/cubit/snoozes_cubit.dart';
import 'package:app/features/snoozes/presentation/widgets/remind_later_check.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/phone_fakes.dart';
import '../support/widget_harness.dart';

void main() {
  late FakeDoseReminders reminders;
  late List<bool> answers;

  setUp(() async {
    reminders = FakeDoseReminders();
    answers = <bool>[];
  });

  Future<void> pressLater(WidgetTester tester) async {
    await pumpArabic(
      tester,
      home: BlocProvider<SnoozesCubit>(
        create: (_) => SnoozesCubit(reminders),
        child: Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () =>
                  unawaited(mayRemindLater(context).then(answers.add)),
              child: const Text('later'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('later'));
    await tester.pumpAndSettle();
  }

  testWidgets('with the notifications on, «ذكّرني لاحقًا» goes on', (
    WidgetTester tester,
  ) async {
    await pressLater(tester);

    expect(answers, <bool>[true]);
    expect(find.text('reminders.snooze_off'.tr()), findsNothing);
  });

  testWidgets('when the phone may be late, it offers the exact minute and '
      'goes on', (WidgetTester tester) async {
    reminders.offered = true;

    await pressLater(tester);
    expect(find.text('reminders.on_time_title'.tr()), findsOneWidget);
    await tester.tap(find.text('reminders.on_time_accept'.tr()));
    await tester.pumpAndSettle();

    expect(reminders.phone.onTimeRequests, 1);
    expect(answers, <bool>[true]);
  });

  testWidgets('«ليس الآن» still goes on and opens nothing', (
    WidgetTester tester,
  ) async {
    reminders.offered = true;

    await pressLater(tester);
    await tester.tap(find.text('reminders.on_time_cancel'.tr()));
    await tester.pumpAndSettle();

    expect(reminders.phone.onTimeRequests, 0);
    expect(answers, <bool>[true]);
  });

  testWidgets('with the notifications off, it says why and puts nothing '
      'off', (WidgetTester tester) async {
    reminders.remindLater = false;

    await pressLater(tester);

    expect(answers, <bool>[false]);
    expect(find.text('reminders.snooze_off'.tr()), findsOneWidget);
  });
}
