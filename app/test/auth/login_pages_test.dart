import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/buttons/provider_button.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/auth/presentation/cubit/agreement_cubit.dart';
import 'package:app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_cubit.dart';
import 'package:app/features/auth/presentation/pages/agreement_screen.dart';
import 'package:app/features/auth/presentation/pages/code_screen.dart';
import 'package:app/features/auth/presentation/pages/login_screen.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/auth_fakes.dart';
import '../support/widget_harness.dart';

const SignInResult _newPerson = SignInResult(
  needsProfile: true,
  needsAgreement: true,
  name: (first: 'Lina', last: 'Salem'),
);

void main() {
  late OfflineAuthRepository auth;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  setUp(() => auth = OfflineAuthRepository());

  Widget page(String text) => Scaffold(body: Text(text));

  Future<void> open(WidgetTester tester, String start) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final AuthUseCase useCase = AuthUseCase(auth);
    ShellRoute shell(List<RouteBase> routes) => ShellRoute(
      builder: (_, _, Widget child) =>
          BlocProvider(create: (_) => SignInCubit(useCase), child: child),
      routes: routes,
    );
    final GoRouter router = GoRouter(
      initialLocation: start,
      routes: <RouteBase>[
        shell(<RouteBase>[
          GoRoute(
            path: Routes.authLogin,
            builder: (_, _) => const LoginScreen(),
          ),
          GoRoute(path: Routes.authCode, builder: (_, _) => const CodeScreen()),
        ]),
        shell(<RouteBase>[
          GoRoute(
            path: Routes.addEmail,
            builder: (_, _) => const LoginScreen(addingEmail: true),
          ),
          GoRoute(
            path: Routes.addEmailCode,
            builder: (_, _) => const CodeScreen(),
          ),
        ]),
        GoRoute(
          path: Routes.agreement,
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => AgreementCubit(useCase)),
              BlocProvider(create: (_) => AuthCubit(useCase)),
            ],
            child: const AgreementScreen(),
          ),
        ),
        GoRoute(path: Routes.auth, builder: (_, _) => page('welcome')),
        GoRoute(path: Routes.today, builder: (_, _) => page('today')),
        GoRoute(
          path: Routes.splash,
          builder: (_, GoRouterState state) => page('${state.uri}'),
        ),
        GoRoute(
          path: Routes.onboarding,
          builder: (_, GoRouterState state) => page('names ${state.extra}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const <Locale>[Locale('ar')],
        startLocale: const Locale('ar'),
        path: 'assets/translations',
        assetLoader: const TestTranslations(),
        child: Builder(
          builder: (BuildContext context) => MaterialApp.router(
            theme: AppTheme.lightTheme,
            locale: context.locale,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.text(key.tr()));
    await tester.pumpAndSettle();
  }

  Future<void> enterCode(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.pumpAndSettle();
  }

  group('LoginScreen', () {
    testWidgets('a code sent to the email signs the person in', (
      WidgetTester tester,
    ) async {
      await open(tester, Routes.authLogin);
      await tester.enterText(find.byType(TextField), 'Lina@Example.com');
      await tap(tester, 'auth.send_code');

      expect(find.textContaining('lina@example.com'), findsOneWidget);
      await enterCode(tester);

      expect(auth.calls, <String>['verify']);
      expect(find.text('today'), findsOneWidget);
    });

    testWidgets('a login that is not valid is said under the field', (
      WidgetTester tester,
    ) async {
      await open(tester, Routes.authLogin);
      await tester.enterText(find.byType(TextField), 'لينا');
      await tap(tester, 'auth.send_code');

      expect(find.text('auth.login_invalid'.tr()), findsOneWidget);
    });

    testWidgets('a build with no providers shows no buttons for them', (
      WidgetTester tester,
    ) async {
      await open(tester, Routes.authLogin);

      expect(find.byType(GoogleButton), findsNothing);
      expect(find.byType(AppleButton), findsNothing);
      expect(find.text('auth.or'.tr()), findsNothing);
    });

    testWidgets('Google opens the next page with the name it gave', (
      WidgetTester tester,
    ) async {
      auth
        ..providers = IdentityProvider.values.toSet()
        ..result = const Success(
          SignInResult(needsProfile: true, name: (first: 'L', last: 'S')),
        );
      await open(tester, Routes.authLogin);
      expect(find.byType(AppleButton), findsOneWidget);

      await tap(tester, 'auth.with_google');

      expect(auth.calls, <String>['google']);
      expect(find.text('names (first: L, last: S)'), findsOneWidget);
    });
  });

  group('adding an email', () {
    testWidgets('the code confirms it for the person signed in', (
      WidgetTester tester,
    ) async {
      await open(tester, Routes.addEmail);
      await tester.enterText(find.byType(TextField), 'lina@example.com');
      await tap(tester, 'auth.send_code');
      await enterCode(tester);

      expect(auth.calls, <String>['confirm']);
      expect(find.text('today'), findsOneWidget);
    });

    testWidgets('it can wait so the reminders are never out of reach', (
      WidgetTester tester,
    ) async {
      await open(tester, Routes.addEmail);
      await tap(tester, 'auth.later');

      expect(find.text(Routes.emailLater), findsOneWidget);
    });
  });

  group('AgreementScreen', () {
    testWidgets('agreeing is recorded before the profile opens', (
      WidgetTester tester,
    ) async {
      auth.result = const Success(
        SignInResult(needsProfile: true, name: (first: 'L', last: 'S')),
      );
      await open(tester, Routes.agreement);
      expect(auth.calls, isEmpty);

      await tap(tester, 'agreement.agree');

      expect(auth.calls, <String>['agree']);
      expect(find.text('names (first: L, last: S)'), findsOneWidget);
    });

    testWidgets('without the server the person stays and can try again', (
      WidgetTester tester,
    ) async {
      auth.result = const Error(NetworkFailure());
      await open(tester, Routes.agreement);
      await tap(tester, 'agreement.agree');

      expect(find.text('error.network'.tr()), findsOneWidget);
      expect(find.byType(AgreementScreen), findsOneWidget);
    });

    test('a new person sees it before anything else', () {
      expect(_newPerson.destination(), StartDestination.agreement);
    });
  });
}
