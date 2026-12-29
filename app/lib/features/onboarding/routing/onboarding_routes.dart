import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/features/account/domain/usecases/signed_in_phone.dart';
import 'package:app/features/onboarding/domain/usecases/welcome_once.dart';

import 'dart:async';

import 'package:app/core/navigation/page_builders.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/features/account/domain/usecases/profile_use_case.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/presentation/cubit/agreement_cubit.dart';
import 'package:app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_cubit.dart';
import 'package:app/features/onboarding/presentation/pages/welcome_screen.dart';
import 'package:app/features/auth/presentation/pages/agreement_screen.dart';
import 'package:app/features/auth/presentation/pages/code_screen.dart';
import 'package:app/features/auth/presentation/pages/login_screen.dart';
import 'package:app/features/circles/presentation/cubit/inbox_cubit.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:app/features/onboarding/presentation/pages/profile_step_screen.dart';
import 'package:app/features/onboarding/presentation/pages/start_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

ShellRoute onboardingShell() => ShellRoute(
  pageBuilder: iosShellPage(
    (context, state, child) => MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => OnboardingCubit(GetIt.I<ProfileUseCase>()),
        ),
        BlocProvider(create: (context) => AuthCubit(GetIt.I<AuthUseCase>())),
        BlocProvider(
          create: (context) => InboxCubit(
            GetIt.I<CircleRequestsUseCase>(),
            GetIt.I<MyCirclesUseCase>(),
          )..load(),
        ),
      ],
      child: child,
    ),
  ),
  routes: <RouteBase>[
    GoRoute(
      path: Routes.onboarding,
      pageBuilder: iosPage(
        (context, state) => ProfileStepScreen(
          name: switch (state.extra) {
            final PersonName name => name,
            _ => null,
          },
        ),
      ),
    ),
    GoRoute(
      path: Routes.onboardingStart,
      pageBuilder: iosPage((context, state) => const StartScreen()),
    ),
    GoRoute(
      path: Routes.addCircle,
      pageBuilder: iosPage(
        (context, state) => const StartScreen(addingCircle: true),
      ),
    ),
  ],
);

ShellRoute signInShell() => ShellRoute(
  pageBuilder: iosShellPage(
    (context, state, child) => BlocProvider(
      create: (context) => SignInCubit(GetIt.I<AuthUseCase>()),
      child: child,
    ),
  ),
  routes: <RouteBase>[
    GoRoute(
      path: Routes.auth,
      redirect: _welcomeOnce,
      pageBuilder: iosPage(
        (context, state) => WelcomeScreen(
          onSeen: () => unawaited(GetIt.I<WelcomeOnce>().markSeen()),
        ),
      ),
    ),
    GoRoute(
      path: Routes.authLogin,
      pageBuilder: iosPage((context, state) => const LoginScreen()),
    ),
    GoRoute(
      path: Routes.authCode,
      pageBuilder: iosPage((context, state) => const CodeScreen()),
    ),
  ],
);

GoRoute agreementRoute() => GoRoute(
  path: Routes.agreement,
  pageBuilder: iosPage(
    (context, state) => MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => AgreementCubit(GetIt.I<AuthUseCase>()),
        ),
        BlocProvider(create: (context) => AuthCubit(GetIt.I<AuthUseCase>())),
      ],
      child: const AgreementScreen(),
    ),
  ),
);

ShellRoute addEmailShell() => ShellRoute(
  pageBuilder: iosShellPage(
    (context, state, child) => BlocProvider(
      create: (context) => SignInCubit(GetIt.I<AuthUseCase>()),
      child: child,
    ),
  ),
  routes: <RouteBase>[
    GoRoute(
      path: Routes.addEmail,
      pageBuilder: iosPage(
        (context, state) => const LoginScreen(addingEmail: true),
      ),
    ),
    GoRoute(
      path: Routes.addEmailCode,
      pageBuilder: iosPage((context, state) => const CodeScreen()),
    ),
  ],
);

// Every way out lands here so the last person leaves nothing on the phone
Future<String?> _welcomeOnce(BuildContext context, GoRouterState state) async {
  unawaited(GetIt.I<SignedInPhone>().forget());
  return await GetIt.I<WelcomeOnce>().seen() ? Routes.authLogin : null;
}
