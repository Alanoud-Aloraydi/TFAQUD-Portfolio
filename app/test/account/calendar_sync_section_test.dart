import 'package:app/features/calendar_sync/domain/usecases/calendar_choices.dart';
import 'package:app/core/utils/app_settings_page.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/features/calendar_sync/presentation/widgets/calendar_sync_circles.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/phone_fakes.dart';
import '../support/widget_harness.dart';

void main() {
  group('CalendarSyncCircleList', () {
    late FakeCalendarSync calendar;

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
      await EasyLocalization.ensureInitialized();
    });

    setUp(() {
      calendar = FakeCalendarSync(<String>{
        'c-1:doses',
        'c-1:measurements',
        'c-1:appointments',
      });
    });

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(600, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('ar')],
          startLocale: const Locale('ar'),
          path: 'assets/translations',
          assetLoader: const TestTranslations(),
          child: Builder(
            builder: (context) => MaterialApp(
              theme: AppTheme.lightTheme,
              locale: context.locale,
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              home: RepositoryProvider<CalendarChoices>.value(
                value: CalendarChoices(calendar),
                child: const Scaffold(
                  body: CalendarSyncCircleList(
                    circles: <CalendarSyncCircle>[
                      (id: 'c-1', name: 'دائرة حامد', leading: null),
                      (id: 'c-2', name: 'دائرة محمد', leading: null),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('one switch a circle, showing the saved choice', (
      tester,
    ) async {
      await open(tester);

      expect(find.byType(CupertinoSwitch), findsNWidgets(2));
      expect(find.text('دائرة حامد'), findsOneWidget);
      expect(find.text('دائرة محمد'), findsOneWidget);
      final List<CupertinoSwitch> switches = tester
          .widgetList<CupertinoSwitch>(find.byType(CupertinoSwitch))
          .toList();
      expect(switches.first.value, isTrue);
      expect(switches.last.value, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('off takes every kind off that circle at once', (tester) async {
      await open(tester);

      await tester.tap(find.byType(CupertinoSwitch).first);
      await tester.pumpAndSettle();

      expect(calendar.on, isEmpty);
      expect(
        tester
            .widgetList<CupertinoSwitch>(find.byType(CupertinoSwitch))
            .first
            .value,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('turning a circle on asks first, then takes every kind', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(find.byType(CupertinoSwitch).last);
      await tester.pumpAndSettle();

      expect(
        find.text('circle_overview.calendar_sync_confirm_title'.tr()),
        findsOneWidget,
      );
      expect(calendar.on, isNot(contains('c-2:doses')));

      await tester.tap(
        find.text('circle_overview.calendar_sync_confirm_cancel'.tr()),
      );
      await tester.pumpAndSettle();
      expect(calendar.on, isNot(contains('c-2:doses')));

      await tester.tap(find.byType(CupertinoSwitch).last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('circle_overview.calendar_sync_confirm_accept'.tr()),
      );
      await tester.pumpAndSettle();

      expect(
        calendar.on,
        containsAll(<String>[
          'c-2:doses',
          'c-2:measurements',
          'c-2:appointments',
        ]),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('«ليس الآن» before the first question asks again next time', (
      tester,
    ) async {
      calendar.access = AppPermission.notAsked;
      await open(tester);
      final Finder ask = find.text(
        'circle_overview.calendar_sync_confirm_title'.tr(),
      );

      await tester.tap(find.byType(CupertinoSwitch).last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('circle_overview.calendar_sync_confirm_cancel'.tr()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CupertinoSwitch).last);
      await tester.pumpAndSettle();

      expect(ask, findsOneWidget);
      expect(find.text('circle_overview.calendar_opening'.tr()), findsNothing);
      expect(calendar.requests, 0);
    });

    testWidgets('a calendar refused in Settings keeps the circle on: its '
        'events are still there', (tester) async {
      calendar.access = AppPermission.denied;
      await open(tester);

      final List<CupertinoSwitch> switches = tester
          .widgetList<CupertinoSwitch>(find.byType(CupertinoSwitch))
          .toList();
      expect(switches.map((CupertinoSwitch s) => s.value), <bool>[true, false]);
    });

    testWidgets('a calendar locked in Settings: an on switch cannot be '
        'turned off either', (tester) async {
      calendar.access = AppPermission.denied;
      final Future<bool> Function() opener = appSettingsOpener;
      appSettingsOpener = () async => true;
      addTearDown(() => appSettingsOpener = opener);
      await open(tester);

      await tester.tap(find.byType(CupertinoSwitch).first);
      await tester.pumpAndSettle();
      await tester.pump(AppMotion.settingsLead + const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final CupertinoSwitch first = tester.widget<CupertinoSwitch>(
        find.byType(CupertinoSwitch).first,
      );
      expect(calendar.on, contains('c-1:doses'));
      expect(first.value, isTrue);
    });

    testWidgets('a calendar refused before: a word, then the phone Settings, '
        'the switch never moves', (tester) async {
      calendar.access = AppPermission.denied;
      int opened = 0;
      final Future<bool> Function() opener = appSettingsOpener;
      appSettingsOpener = () async {
        opened++;
        return false;
      };
      addTearDown(() => appSettingsOpener = opener);
      await open(tester);

      await tester.tap(find.byType(CupertinoSwitch).last);
      await tester.pump();

      expect(
        find.text('circle_overview.calendar_sync_confirm_title'.tr()),
        findsNothing,
      );
      expect(
        find.text('circle_overview.calendar_opening'.tr()),
        findsOneWidget,
      );
      expect(calendar.on, isNot(contains('c-2:doses')));
      await tester.pumpAndSettle();
      await tester.pump(AppMotion.settingsLead - const Duration(seconds: 1));
      expect(opened, 0);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(
        find.text('circle_overview.open_settings_failed'.tr()),
        findsOneWidget,
      );
      expect(calendar.requests, 0);
    });
  });
}
