import 'package:app/core/errors/network_failures.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/domain/usecases/delete_account.dart';
import 'package:app/features/account/domain/usecases/load_account.dart';
import 'package:app/features/account/domain/usecases/profile_use_case.dart';
import 'package:app/features/account/domain/usecases/save_account_profile.dart';
import 'package:app/features/account/presentation/cubit/account_cubit.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_name_screen.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/auth_fakes.dart';
import '../support/circles_fakes.dart';
import '../support/home_fakes.dart';
import '../support/widget_harness.dart';

void main() {
  group('the names of the simplified account', () {
    setUpAll(initTestLocalization);

    late OfflineProfileRepository profile;
    late AccountCubit cubit;
    bool? answer;

    setUp(() {
      answer = null;
      profile = OfflineProfileRepository();
      final CirclesFakeRepository circles = CirclesFakeRepository();
      final CirclesUseCase useCase = CirclesUseCase(circles);
      final CircleRequestsUseCase requests = CircleRequestsUseCase(circles);
      final MyCirclesUseCase home = MyCirclesUseCase(HomeFakeRepository());
      cubit = AccountCubit(
        requests,
        loadAccount: LoadAccount(useCase, requests, home),
        saveProfile: SaveAccountProfile(ProfileUseCase(profile), home),
        deleteAccount: DeleteAccount(
          useCase,
          AuthUseCase(OfflineAuthRepository()),
        ),
      );
    });
    tearDown(() => cubit.close());

    Future<void> open(WidgetTester tester) async {
      await cubit.load();
      final GoRouter router = GoRouter(
        routes: <RouteBase>[
          GoRoute(
            path: '/',
            builder: (context, _) => TextButton(
              onPressed: () async =>
                  answer = await context.push<bool>('/names'),
              child: const Text('open'),
            ),
          ),
          GoRoute(
            path: '/names',
            builder: (_, _) => BlocProvider<AccountCubit>.value(
              value: cubit,
              child: const SimplifiedNameScreen(),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await pumpArabic(tester, router: router);
      tester.view.physicalSize = const Size(400, 2400);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('open filled with the three names', (tester) async {
      await open(tester);

      expect(find.byType(TextField), findsNWidgets(3));
      expect(find.text('Reem'), findsNWidgets(2));
      expect(find.text('Alahmadi'), findsOneWidget);
    });

    testWidgets('one left empty is marked and nothing is saved', (
      tester,
    ) async {
      await open(tester);

      await tester.enterText(find.byType(TextField).at(2), '');
      await tester.tap(find.text('account.save'.tr()));
      await tester.pumpAndSettle();

      expect(find.text('common.field_required'.tr()), findsOneWidget);
      expect(profile.saved, isEmpty);
    });

    testWidgets('a save sends the names alone and closes the page', (
      tester,
    ) async {
      await open(tester);

      await tester.enterText(find.byType(TextField).at(2), 'Rose');
      await tester.tap(find.text('account.save'.tr()));
      await tester.pumpAndSettle();

      expect(profile.saved, const <ProfileChanges>[
        ProfileChanges(
          firstName: 'Reem',
          lastName: 'Alahmadi',
          displayName: 'Rose',
        ),
      ]);
      expect(answer, isTrue);
      expect(find.byType(SimplifiedNameScreen), findsNothing);
    });

    testWidgets('a refused save says why and keeps what was typed', (
      tester,
    ) async {
      await open(tester);
      profile.result = const Error(NetworkFailure());

      await tester.enterText(find.byType(TextField).at(2), 'Rose');
      await tester.tap(find.text('account.save'.tr()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('error.network'.tr()), findsOneWidget);
      expect(find.text('Rose'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });
  });
}
