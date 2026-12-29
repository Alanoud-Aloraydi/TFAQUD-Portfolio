import 'package:app/core/navigation/routes.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// The page of a destination or null while the app does not know it yet
String? startRoute(StartDestination destination) => switch (destination) {
  StartDestination.checking || StartDestination.unavailable => null,
  StartDestination.signIn => Routes.auth,
  StartDestination.agreement => Routes.agreement,
  StartDestination.onboarding => Routes.onboarding,
  StartDestination.addEmail => Routes.addEmail,
  StartDestination.simplifiedHome => Routes.simplifiedMode,
  StartDestination.home => Routes.today,
};

void goSignedIn(BuildContext context, SignInResult result) =>
    context.go(startRoute(result.destination())!, extra: result.name);
