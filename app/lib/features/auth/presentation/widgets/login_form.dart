import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/feedback/inline_error.dart';
import 'package:app/core/widgets/forms/login_field.dart';
import 'package:app/core/widgets/layout/step_header.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_cubit.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_state.dart';
import 'package:app/features/auth/presentation/widgets/provider_buttons.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class LoginForm extends StatelessWidget {
  const LoginForm({
    super.key,
    required this.controller,
    required this.state,
    required this.addingEmail,
    required this.onProvider,
  });

  final TextEditingController controller;
  final SignInState state;
  final bool addingEmail;
  final ValueChanged<IdentityProvider> onProvider;

  @override
  Widget build(BuildContext context) {
    final String page = addingEmail ? 'auth.add_email' : 'auth.login';
    final Set<IdentityProvider> providers = addingEmail
        ? const <IdentityProvider>{}
        : context.read<SignInCubit>().providers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StepHeader(
          title: context.tr('${page}_title'),
          subtitle: context.tr('${page}_subtitle'),
          onBack: context.canPop() ? () => context.pop() : null,
        ),
        const SizedBox(height: AppSpacing.xl),
        LoginField(
          controller: controller,
          label: addingEmail ? context.tr('account.email') : null,
          // The keyboard would hide the buttons of Google and Apple
          autofocus: providers.isEmpty,
          error: state.showLoginError ? context.tr('${page}_invalid') : null,
          autofillHints: const <String>[AutofillHints.email],
          onChanged: context.read<SignInCubit>().loginChanged,
        ),
        if (state.errorKey != null) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          InlineError(messageKey: state.errorKey!),
        ],
        if (providers.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xl),
          ProviderButtons(
            providers: providers,
            onPressed: state.busy ? null : onProvider,
          ),
        ],
      ],
    );
  }
}

class SignInStepFrame extends StatelessWidget {
  const SignInStepFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: child,
        ),
      ),
    );
  }
}

class SignInStepColumn extends StatelessWidget {
  const SignInStepColumn({super.key, required this.form, required this.button});

  final Widget form;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: form,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        button,
      ],
    );
  }
}
