import 'package:app/app/router/app_router.dart';
import 'package:app/core/widgets/layout/fading_branches.dart';
import 'package:app/core/widgets/navigation/glass_capsule_button.dart';
import 'package:app/features/account/presentation/pages/account_edit_screen.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/home/presentation/widgets/home_shell_view.dart';
import 'package:app/features/shell/presentation/widgets/app_shell.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/app_shell_harness.dart';
import '../support/home_fakes.dart';

void main() {
  setUpShellApp();

  group('AppShell', () {
    testWidgets('nothing dims the tab pages', (WidgetTester tester) async {
      await pumpApp(tester);

      expect(
        find.descendant(
          of: find.byType(FadingBranches),
          matching: find.byWidgetPredicate(
            (Widget widget) =>
                widget is ModalBarrier && (widget.color?.a ?? 0) > 0,
          ),
        ),
        findsNothing,
      );
    });

    testWidgets('shows the top bar actions, four tabs and the add button', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      expect(find.byTooltip('topbar.account'.tr()), findsOneWidget);
      expect(find.byTooltip('topbar.notifications'.tr()), findsOneWidget);
      expect(find.byType(HomeWidget), findsOneWidget);
      expect(find.byTooltip('tab.add'.tr()), findsOneWidget);
      expect(
        tester.widget<GlassAddButton>(find.byType(GlassAddButton)).onPressed,
        isNull,
      );
      final account = tester.getCenter(find.byTooltip('topbar.account'.tr()));
      final switcher = tester.getCenter(find.byType(HomeWidget));
      final bell = tester.getCenter(
        find.byTooltip('topbar.notifications'.tr()),
      );
      expect(account.dx, greaterThan(switcher.dx));
      expect(switcher.dx, greaterThan(bell.dx));
      for (final String key in <String>[
        'tab.today',
        'tab.plan',
        'tab.record',
        'tab.circle',
      ]) {
        expect(inBar(key.tr()), findsWidgets);
      }
    });

    testWidgets('every tab keeps both bars and selection', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      await chooseCircle(tester, 'Circle two');

      for (final String key in <String>[
        'tab.plan',
        'tab.record',
        'tab.circle',
        'tab.today',
      ]) {
        await tester.tap(inBar(key.tr()).first);
        await tester.pumpAndSettle();
        expect(
          AppRouter.router.routeInformationProvider.value.uri.path,
          '/${key.split('.').last}',
        );
        expect(
          find.descendant(
            of: find.byType(HomeWidget),
            matching: find.text('Circle two'),
          ),
          findsOneWidget,
        );
        expect(find.byType(AppBottomBar), findsOneWidget);
        expect(find.byTooltip('topbar.account'.tr()), findsOneWidget);
      }
    });

    testWidgets('the add sheet offers only the areas the member may edit', (
      WidgetTester tester,
    ) async {
      home.response = Success(
        homeData(
          circles: const <CareCircleSummary>[
            CareCircleSummary(
              id: 'one',
              name: 'Circle one',
              canManageMeasurements: true,
              canManageAppointments: false,
            ),
          ],
        ),
      );
      await pumpApp(tester);

      await tester.tap(find.byTooltip('tab.add'.tr()));
      await tester.pumpAndSettle();

      expect(find.text('add.measurement'.tr()), findsOneWidget);
      expect(find.text('add.medication'.tr()), findsNothing);
      expect(find.text('add.appointment'.tr()), findsNothing);
    });

    testWidgets('an admin opens the add sheet', (WidgetTester tester) async {
      home.response = Success(
        homeData(
          circles: const <CareCircleSummary>[
            CareCircleSummary(
              id: 'one',
              name: 'Circle one',
              canManageMedications: true,
            ),
          ],
        ),
      );
      await pumpApp(tester);

      final Finder addTitle = find.text('add.title'.tr());
      final int behindTheSheet = tester.widgetList(addTitle).length;

      await tester.tap(find.byTooltip('tab.add'.tr()));
      await tester.pumpAndSettle();

      expect(addTitle, findsNWidgets(behindTheSheet + 1));

      await tester.tap(find.text('add.medication'.tr()));
      await tester.pumpAndSettle();
      expect(find.text('medications.add_title'.tr()), findsOneWidget);
      final save = find.text('medications.save_changes'.tr());
      await tester.tap(save);
      await tester.pump();
      expect(find.text('common.field_required'.tr()), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byType(TextField).first)
            .focusNode!
            .hasFocus,
        isTrue,
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 1000),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });

    testWidgets('no circles shows the empty state with a way to create one', (
      WidgetTester tester,
    ) async {
      home.response = Success(homeData(circles: <CareCircleSummary>[]));
      await pumpApp(tester);
      expect(find.text('home.no_circles'.tr()), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'home.create_circle'.tr()),
        findsOneWidget,
      );
      final GlassCapsuleButton addCircle = tester.widget<GlassCapsuleButton>(
        find.descendant(
          of: find.byType(HomeWidget),
          matching: find.byType(GlassCapsuleButton),
        ),
      );
      expect(addCircle.label, 'topbar.add_circle'.tr());
      expect(addCircle.onPressed, isNotNull);
      final IconButton bell = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) =>
              widget is IconButton &&
              widget.tooltip == 'topbar.notifications'.tr(),
        ),
      );
      expect(bell.onPressed, isNotNull);
      expect(find.byType(Badge), findsNothing);
    });

    testWidgets(
      'account rises as a modal page and its close button returns to the shell',
      (WidgetTester tester) async {
        await pumpApp(tester);

        await tester.tap(find.byTooltip('topbar.account'.tr()));
        await tester.pumpAndSettle();
        expect(find.byType(AccountScreen), findsOneWidget);
        expect(find.text('account.title'.tr()), findsOneWidget);
        expect(find.byType(AppBottomBar), findsNothing);
        final PageRoute<dynamic> route =
            ModalRoute.of(tester.element(find.byType(AccountScreen)))!
                as PageRoute<dynamic>;
        expect(route.fullscreenDialog, isTrue);
        expect(find.text('common.back'.tr()), findsNothing);

        final int reads = prayerTimes.reads;
        await tester.tap(find.byTooltip('common.close'.tr()));
        await tester.pumpAndSettle();
        expect(find.byType(AppBottomBar), findsOneWidget);
        // The person may have changed their city there
        expect(prayerTimes.reads, reads + 1);
      },
    );

    testWidgets('a city typed by hand asks for a listed one without an error', (
      WidgetTester tester,
    ) async {
      prayerTimes.cityListed = false;
      await pumpApp(tester);

      expect(find.text('prayer_times.city_unknown'.tr()), findsOneWidget);
      expect(find.text('prayer_times.unavailable'.tr()), findsNothing);
      expect(find.text('auth.retry'.tr()), findsNothing);
    });
  });
}
