import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/core/utils/watched.dart';
import 'package:app/core/utils/app_settings_page.dart';

import 'dart:async';

import 'package:app/core/storage/shared_preferences_store.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/reminders/domain/usecases/reminders_enabled.dart';
import 'package:app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:app/features/reminders/presentation/widgets/notifications_tap.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/widget_harness.dart';

class _Reminders extends Fake implements DoseReminders {
  int asks = 0;

  @override
  final RemindersEnabled enabled = RemindersEnabled(
    const SharedPreferencesStore(),
  );

  @override
  final WatchedValue<AppPermission?> allowed = WatchedValue<AppPermission?>(
    null,
  );

  @override
  final WatchedValue<Map<String, TaskSnooze>> snoozes =
      WatchedValue<Map<String, TaskSnooze>>(const <String, TaskSnooze>{});

  @override
  final WatchedValue<bool> onTime = WatchedValue<bool>(true);

  @override
  Future<AppPermission> requestPermission() async {
    asks++;
    return AppPermission.granted;
  }
}

void main() {
  late _Reminders reminders;
  int settingsOpened = 0;

  setUpAll(initTestLocalization);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    reminders = _Reminders();
    settingsOpened = 0;
    final Future<bool> Function() opener = appSettingsOpener;
    appSettingsOpener = () async {
      settingsOpened++;
      return false;
    };
    addTearDown(() => appSettingsOpener = opener);
  });

  Future<void> switchOn(
    WidgetTester tester,
    AppPermission allowed, {
    bool wanted = true,
  }) async {
    await pumpArabic(
      tester,
      home: BlocProvider<RemindersCubit>(
        create: (_) => RemindersCubit(reminders),
        child: Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () =>
                  unawaited(tapNotifications(context, allowed, wanted: wanted)),
              child: const Text('on'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('on'));
    await tester.pump();
  }

  Finder title() => find.text('account.notifications_confirm_title'.tr());

  group('The notifications switch', () {
    testWidgets('never asked: what they are for, then the phone asks', (
      tester,
    ) async {
      await switchOn(tester, AppPermission.notAsked);

      expect(title(), findsOneWidget);
      expect(reminders.asks, 0);
      await tester.tap(find.text('account.notifications_confirm_accept'.tr()));
      await tester.pumpAndSettle();
      expect(reminders.asks, 1);
    });

    testWidgets('never asked and «ليس الآن»: the phone is not asked', (
      tester,
    ) async {
      await switchOn(tester, AppPermission.notAsked);

      await tester.tap(find.text('account.notifications_confirm_cancel'.tr()));
      await tester.pumpAndSettle();
      expect(reminders.asks, 0);
    });

    testWidgets('refused before: a word first, then the phone Settings', (
      tester,
    ) async {
      await switchOn(tester, AppPermission.denied);

      expect(title(), findsNothing);
      expect(find.text('account.notifications_opening'.tr()), findsOneWidget);
      await tester.pumpAndSettle();
      await tester.pump(AppMotion.settingsLead - const Duration(seconds: 1));
      expect(settingsOpened, 0);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(settingsOpened, 1);
      expect(
        find.text('account.notifications_settings_failed'.tr()),
        findsOneWidget,
      );
      expect(reminders.asks, 0);
    });

    testWidgets('allowed and off in the app: on again after the same '
        'question as the calendar', (tester) async {
      await reminders.enabled.set(false);
      await switchOn(tester, AppPermission.granted);
      await tester.pumpAndSettle();

      expect(title(), findsOneWidget);
      await tester.tap(find.text('account.notifications_confirm_accept'.tr()));
      await tester.pumpAndSettle();
      expect(reminders.enabled.on.value, isTrue);
      expect(reminders.asks, 0);
    });

    testWidgets('allowed: turning them off asks nothing', (tester) async {
      await switchOn(tester, AppPermission.granted, wanted: false);
      await tester.pumpAndSettle();

      expect(title(), findsNothing);
      expect(reminders.enabled.on.value, isFalse);
    });
  });
}
