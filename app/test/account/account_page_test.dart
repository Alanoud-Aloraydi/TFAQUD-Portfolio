import 'package:app/core/errors/login_failures.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/utils/time_zones.dart';
import 'package:app/features/account/presentation/pages/account_edit_screen.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/received_circle_request.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_shell_harness.dart';
import '../support/circles_fakes.dart';

void main() {
  setUpShellApp();

  group('Account page', () {
    Future<void> openAccount(WidgetTester tester) async {
      tallPhone(tester);
      await pumpApp(tester);
      await tester.tap(find.byTooltip('topbar.account'.tr()));
      await tester.pumpAndSettle();
    }

    Future<void> openSheet(WidgetTester tester, String rowLabel) async {
      await tester.tap(find.text(rowLabel));
      await tester.pumpAndSettle();
    }

    Future<void> openEdit(WidgetTester tester) async {
      await tester.tap(find.byTooltip('account.edit'.tr()));
      await tester.pumpAndSettle();
    }

    final PatientClock riyadh = PatientClock(defaultPatientZone);
    final DateTime today = riyadh.today();
    final DateTime fiveDaysAgo = riyadh.momentOf(
      DateTime.utc(today.year, today.month, today.day - 5),
      '12:00',
    );

    testWidgets('shows the names, the phone number and the sign-out rows', (
      WidgetTester tester,
    ) async {
      await openAccount(tester);

      expect(find.text('account.my_data'.tr()), findsOneWidget);
      expect(find.text('account.display_name'.tr()), findsOneWidget);
      expect(find.text('Reem'), findsOneWidget);
      expect(find.text('account.full_name'.tr()), findsOneWidget);
      expect(find.text('Reem Alahmadi'), findsNWidgets(2));
      expect(find.text('account.phone'.tr()), findsOneWidget);
      expect(find.text('+966 50 123 4567'), findsOneWidget);
      expect(find.text('reem_90'), findsOneWidget);
      expect(find.text('reem@example.com'), findsNWidgets(2));
      expect(find.text('account.medical_note'.tr()), findsOneWidget);
      expect(find.text('legal.support'.tr()), findsOneWidget);
      expect(find.text('auth.sign_out'.tr()), findsOneWidget);
      expect(find.text('account.delete_account'.tr()), findsOneWidget);
      expect(find.text('account.awaiting_title'.tr()), findsNothing);
    });

    testWidgets('a failure to load can be tried again', (
      WidgetTester tester,
    ) async {
      circles.account = const Error(NetworkFailure());
      await openAccount(tester);
      expect(find.text('error.network'.tr()), findsOneWidget);
      expect(find.text('account.my_data'.tr()), findsNothing);

      circles.account = const Success(CirclesFakeRepository.reem);
      await tester.tap(find.text('auth.retry'.tr()));
      await tester.pumpAndSettle();
      expect(find.text('account.my_data'.tr()), findsOneWidget);
    });

    testWidgets('lists the circles that wait for the patient', (
      WidgetTester tester,
    ) async {
      circles.inbox = Success(
        CircleInbox(
          sent: <SentCircleRequest>[
            SentCircleRequest(
              id: 'request-1',
              addressee: 'noura@example.com',
              proposedAppMode: CircleAppMode.simplified,
              status: CircleRequestStatus.pending,
              createdAt: fiveDaysAgo,
            ),
            const SentCircleRequest(
              id: 'request-2',
              addressee: 'sami_1',
              proposedAppMode: CircleAppMode.detailed,
              status: CircleRequestStatus.accepted,
            ),
            const SentCircleRequest(
              id: 'request-3',
              addressee: 'huda@example.com',
              proposedAppMode: CircleAppMode.simplified,
              status: CircleRequestStatus.declined,
            ),
          ],
          received: const <ReceivedCircleRequest>[],
          invitations: const <ReceivedInvitation>[],
        ),
      );
      await openAccount(tester);

      expect(find.text('account.awaiting_title'.tr()), findsOneWidget);
      expect(find.text('noura@example.com'), findsOneWidget);
      expect(find.text('sami_1'), findsOneWidget);
      expect(find.text('أمي'), findsNothing);
      expect(
        find.text('account.sent_days_few'.tr(args: <String>['5'])),
        findsOneWidget,
      );
      expect(find.text('circles.request_status_pending'.tr()), findsOneWidget);
      expect(find.text('account.status_accepted_short'.tr()), findsOneWidget);
      expect(find.text('huda@example.com'), findsNothing);
    });

    group('a request that waits', () {
      setUp(() {
        circles.inbox = Success(
          CircleInbox(
            sent: <SentCircleRequest>[
              SentCircleRequest(
                id: 'request-1',
                addressee: 'noura@example.com',
                proposedAppMode: CircleAppMode.simplified,
                status: CircleRequestStatus.pending,
                createdAt: fiveDaysAgo,
              ),
            ],
            received: const <ReceivedCircleRequest>[],
            invitations: const <ReceivedInvitation>[],
          ),
        );
      });

      testWidgets('opens its details', (WidgetTester tester) async {
        await openAccount(tester);
        await openSheet(tester, 'noura@example.com');

        expect(find.text('account.request_sheet_title'.tr()), findsOneWidget);
        expect(find.text('noura@example.com'), findsWidgets);
        expect(find.text('circles.mode_simplified'.tr()), findsOneWidget);
        expect(find.text('circles.cancel_request'.tr()), findsOneWidget);
      });

      testWidgets('is canceled after the sender agrees', (
        WidgetTester tester,
      ) async {
        await openAccount(tester);
        await openSheet(tester, 'noura@example.com');

        await tester.tap(find.text('circles.cancel_request'.tr()));
        await tester.pumpAndSettle();
        expect(find.text('circles.cancel_confirm_title'.tr()), findsOneWidget);
        expect(
          find.text('circles.cancel_confirm_body_sender'.tr()),
          findsOneWidget,
        );
        await tester.tap(find.text('circles.cancel_confirm_yes'.tr()));
        await tester.pumpAndSettle();

        expect(circles.canceledIds, <String>['request-1']);
        expect(find.text('account.request_sheet_title'.tr()), findsNothing);
        expect(find.text('account.awaiting_title'.tr()), findsNothing);
        expect(find.text('account.request_canceled'.tr()), findsOneWidget);
      });

      testWidgets('stays when the sender says no', (WidgetTester tester) async {
        await openAccount(tester);
        await openSheet(tester, 'noura@example.com');

        await tester.tap(find.text('circles.cancel_request'.tr()));
        await tester.pumpAndSettle();
        await tester.tap(find.text('circles.cancel_confirm_no'.tr()));
        await tester.pumpAndSettle();

        expect(circles.canceledIds, isEmpty);
        expect(find.text('account.request_sheet_title'.tr()), findsOneWidget);
      });

      testWidgets('stays when the server refuses, and says why', (
        WidgetTester tester,
      ) async {
        circles.canceled = const Error(NetworkFailure());
        await openAccount(tester);
        await openSheet(tester, 'noura@example.com');

        await tester.tap(find.text('circles.cancel_request'.tr()));
        await tester.pumpAndSettle();
        await tester.tap(find.text('circles.cancel_confirm_yes'.tr()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('error.network'.tr()), findsOneWidget);
        expect(find.text('account.request_sheet_title'.tr()), findsOneWidget);
      });
    });

    group('changing the names', () {
      Finder nameField(int index) => find.byType(TextField).at(index);

      String fieldText(WidgetTester tester, int index) =>
          tester.widget<TextField>(nameField(index)).controller!.text;

      testWidgets('the edit button opens the edit page with the saved names', (
        WidgetTester tester,
      ) async {
        await openAccount(tester);
        await openEdit(tester);

        expect(find.byType(AccountEditScreen), findsOneWidget);
        expect(find.text('account.edit_title'.tr()), findsOneWidget);
        expect(find.byType(TextField), findsNWidgets(5));
        expect(fieldText(tester, 0), 'Reem');
        expect(fieldText(tester, 1), 'Alahmadi');
        expect(fieldText(tester, 2), 'Reem');
        expect(fieldText(tester, 3), 'reem_90');
        expect(fieldText(tester, 4), '50 123 4567');
      });

      testWidgets('the three names are saved and the page shows them', (
        WidgetTester tester,
      ) async {
        await openAccount(tester);
        await openEdit(tester);

        await tester.enterText(nameField(0), 'Layla');
        await tester.enterText(nameField(1), 'Salem');
        await tester.enterText(nameField(2), 'Lulu');
        circles.account = const Success(
          AccountSummary(
            firstName: 'Layla',
            lastName: 'Salem',
            displayName: 'Lulu',
            phoneNumber: '+966501234567',
          ),
        );
        await tester.tap(find.text('account.save'.tr()));
        await tester.pumpAndSettle();

        expect(
          onboarding.saved.single,
          const ProfileChanges(
            firstName: 'Layla',
            lastName: 'Salem',
            displayName: 'Lulu',
          ),
        );
        expect(find.byType(AccountEditScreen), findsNothing);
        expect(find.text('Layla Salem'), findsNWidgets(2));
        expect(find.text('Lulu'), findsOneWidget);
      });

      testWidgets('an empty name is marked and nothing is sent', (
        WidgetTester tester,
      ) async {
        await openAccount(tester);
        await openEdit(tester);

        await tester.enterText(nameField(2), '');
        await tester.tap(find.text('account.save'.tr()));
        await tester.pumpAndSettle();

        expect(onboarding.saved, isEmpty);
        expect(find.text('common.field_required'.tr()), findsOneWidget);
        expect(find.byType(AccountEditScreen), findsOneWidget);
      });

      testWidgets('a taken username is said under its field', (
        WidgetTester tester,
      ) async {
        onboarding.result = const Error(UsernameTakenFailure());
        await openAccount(tester);
        await openEdit(tester);

        await tester.enterText(nameField(3), '@Lina ');
        await tester.tap(find.text('account.save'.tr()));
        await tester.pumpAndSettle();

        expect(onboarding.saved.single.username, 'lina');
        expect(find.text('account.username_taken'.tr()), findsOneWidget);
        expect(find.byType(AccountEditScreen), findsOneWidget);
      });

      testWidgets('a refusal shows its text and keeps the edit page', (
        WidgetTester tester,
      ) async {
        onboarding.result = const Error(NetworkFailure());
        await openAccount(tester);
        await openEdit(tester);

        await tester.enterText(nameField(2), 'Ree');
        await tester.tap(find.text('account.save'.tr()));
        await tester.pumpAndSettle();

        expect(find.text('error.network'.tr()), findsOneWidget);
        expect(find.byType(AccountEditScreen), findsOneWidget);
        expect(fieldText(tester, 2), 'Ree');
      });
    });

    group('signing out and deleting', () {
      Finder inDialog(String text) =>
          find.descendant(of: findAlert(), matching: find.text(text));

      testWidgets('sign out ends the session and opens the sign-in page', (
        WidgetTester tester,
      ) async {
        await openAccount(tester);

        await tester.tap(find.text('auth.sign_out'.tr()));
        await tester.pumpAndSettle();
        expect(find.text('auth.sign_out_title'.tr()), findsOneWidget);
        await tester.tap(inDialog('auth.sign_out'.tr()));
        await tester.pumpAndSettle();

        expect(auth.signOuts, 1);
        expect(
          AppRouter.router.routeInformationProvider.value.uri.path,
          Routes.auth,
        );
        expect(find.text('intro.p1.title'.tr()), findsOneWidget);
        expect(find.text('intro.demo.noura_circle'.tr()), findsOneWidget);
        expect(find.text('intro.skip'.tr()), findsOneWidget);
        await tester.tap(find.text('intro.next'.tr()));
        await tester.pumpAndSettle();
        expect(find.text('intro.p2.title'.tr()), findsOneWidget);
        expect(find.text('intro.demo.alanoud'.tr()), findsOneWidget);
      });

      testWidgets(
        'after «تخطي» the welcome does not show again on this phone',
        (WidgetTester tester) async {
          addTearDown(
            () => SharedPreferences.setMockInitialValues(<String, Object>{}),
          );
          await openAccount(tester);
          await tester.tap(find.text('auth.sign_out'.tr()));
          await tester.pumpAndSettle();
          await tester.tap(inDialog('auth.sign_out'.tr()));
          await tester.pumpAndSettle();
          await tester.tap(find.text('intro.skip'.tr()));
          await tester.pumpAndSettle();
          expect(find.text('auth.login_title'.tr()), findsOneWidget);

          AppRouter.router.go(Routes.auth);
          await tester.pumpAndSettle();

          expect(
            AppRouter.router.routeInformationProvider.value.uri.path,
            Routes.authLogin,
          );
          expect(find.text('intro.p1.title'.tr()), findsNothing);
          expect(find.text('auth.login_title'.tr()), findsOneWidget);
          expect(find.text('common.back'.tr()), findsNothing);
        },
      );

      testWidgets('deleting asks first, and "no" deletes nothing', (
        WidgetTester tester,
      ) async {
        await openAccount(tester);

        await tester.tap(find.text('account.delete_account'.tr()));
        await tester.pumpAndSettle();
        expect(inDialog('account.delete_title'.tr()), findsOneWidget);
        expect(inDialog('account.delete_body'.tr()), findsOneWidget);

        await tester.tap(inDialog('common.cancel'.tr()));
        await tester.pumpAndSettle();

        expect(circles.deletions, isEmpty);
        expect(auth.signOuts, 0);
        expect(findAlert(), findsNothing);
        expect(find.byType(AccountScreen), findsOneWidget);
      });

      testWidgets('"yes" deletes the account and opens the sign-in page', (
        WidgetTester tester,
      ) async {
        await openAccount(tester);

        await tester.tap(find.text('account.delete_account'.tr()));
        await tester.pumpAndSettle();
        await tester.tap(inDialog('account.delete_confirm'.tr()));
        await tester.pumpAndSettle();

        expect(circles.deletions, <AccountDeletion>[const AccountDeletion()]);
        expect(auth.signOuts, 1);
        expect(
          AppRouter.router.routeInformationProvider.value.uri.path,
          Routes.auth,
        );
      });

      testWidgets('the patient of a circle chooses what happens to it', (
        WidgetTester tester,
      ) async {
        circles.deleted = const Error(PatientChoiceRequiredFailure());
        await openAccount(tester);

        await tester.tap(find.text('account.delete_account'.tr()));
        await tester.pumpAndSettle();
        await tester.tap(inDialog('account.delete_confirm'.tr()));
        await tester.pumpAndSettle();

        expect(inDialog('account.patient_choice_title'.tr()), findsOneWidget);
        expect(auth.signOuts, 0);

        circles.deleted = const Success(null);
        await tester.tap(inDialog('account.patient_choice_keep'.tr()));
        await tester.pumpAndSettle();

        expect(circles.deletions, <AccountDeletion>[
          const AccountDeletion(),
          const AccountDeletion(patientChoice: PatientChoice.keep),
        ]);
        expect(auth.signOuts, 1);
      });

      testWidgets('stopping at the choice deletes nothing', (
        WidgetTester tester,
      ) async {
        circles.deleted = const Error(PatientChoiceRequiredFailure());
        await openAccount(tester);

        await tester.tap(find.text('account.delete_account'.tr()));
        await tester.pumpAndSettle();
        await tester.tap(inDialog('account.delete_confirm'.tr()));
        await tester.pumpAndSettle();
        await tester.tap(inDialog('common.cancel'.tr()));
        await tester.pumpAndSettle();

        expect(circles.deletions, <AccountDeletion>[const AccountDeletion()]);
        expect(auth.signOuts, 0);
        expect(findAlert(), findsNothing);
      });

      testWidgets('the only manager of a circle agrees to delete it too', (
        WidgetTester tester,
      ) async {
        circles.deleted = const Error(LastManagerFailure());
        await openAccount(tester);

        await tester.tap(find.text('account.delete_account'.tr()));
        await tester.pumpAndSettle();
        await tester.tap(inDialog('account.delete_confirm'.tr()));
        await tester.pumpAndSettle();

        expect(inDialog('account.last_manager_title'.tr()), findsOneWidget);
        expect(inDialog('account.last_manager_body'.tr()), findsOneWidget);

        circles.deleted = const Success(null);
        await tester.tap(inDialog('account.last_manager_confirm'.tr()));
        await tester.pumpAndSettle();

        expect(
          circles.deletions.last,
          const AccountDeletion(deleteLastManagedCircles: true),
        );
        expect(auth.signOuts, 1);
      });

      testWidgets('another failure shows its text and keeps the account', (
        WidgetTester tester,
      ) async {
        circles.deleted = const Error(NetworkFailure());
        await openAccount(tester);

        await tester.tap(find.text('account.delete_account'.tr()));
        await tester.pumpAndSettle();
        await tester.tap(inDialog('account.delete_confirm'.tr()));
        await tester.pumpAndSettle();

        expect(find.text('error.network'.tr()), findsOneWidget);
        expect(auth.signOuts, 0);
        expect(find.byType(AccountScreen), findsOneWidget);
      });
    });
  });
}
