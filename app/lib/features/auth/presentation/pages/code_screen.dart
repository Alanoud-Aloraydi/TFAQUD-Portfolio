import 'package:app/core/navigation/routes.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:app/core/widgets/feedback/inline_error.dart';
import 'package:app/core/widgets/layout/step_header.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_cubit.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_state.dart';
import 'package:app/features/auth/presentation/start_route.dart';
import 'package:app/features/auth/presentation/widgets/login_form.dart';
import 'package:app/features/auth/presentation/widgets/otp_field.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CodeScreen extends StatelessWidget {
  const CodeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) context.read<SignInCubit>().backToLogin();
      },
      child: SignInStepFrame(
        child: BlocConsumer<SignInCubit, SignInState>(
          listenWhen: (SignInState before, SignInState after) =>
              before.status != SignInStatus.verified &&
              after.status == SignInStatus.verified,
          listener: (BuildContext context, SignInState state) =>
              goSignedIn(context, state.result!),
          builder: (BuildContext context, SignInState state) {
            return SignInStepColumn(
              form: CodeForm(state: state),
              button: PillButton(
                label: context.tr('auth.confirm'),
                isLoading:
                    state.status == SignInStatus.verifying ||
                    state.status == SignInStatus.verified,
                onPressed: context.read<SignInCubit>().verify,
              ),
            );
          },
        ),
      ),
    );
  }
}

class CodeForm extends StatelessWidget {
  const CodeForm({super.key, required this.state});

  final SignInState state;

  @override
  Widget build(BuildContext context) {
    final String sentTo = state.login.contains('@')
        ? context.tr(
            'auth.code_sent_to',
            args: <String>[ltrIsolate(state.login)],
          )
        : context.tr(
            'auth.code_sent_to_username',
            args: <String>[ltrIsolate(state.login)],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StepHeader(
          title: context.tr('auth.code_title'),
          subtitle: sentTo,
          onBack: () => leaveCodePage(context),
        ),
        const SizedBox(height: AppSpacing.sm),
        EditLoginButton(onPressed: () => leaveCodePage(context)),
        const SizedBox(height: AppSpacing.lg),
        OtpField(
          length: SignInCubit.codeLength,
          value: state.code,
          hasError: state.errorKey != null,
          onChanged: context.read<SignInCubit>().codeChanged,
          onCompleted: (_) => context.read<SignInCubit>().verify(),
        ),
        if (state.errorKey != null) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          InlineError(messageKey: state.errorKey!),
        ],
        const SizedBox(height: AppSpacing.lg),
        CodeResendLine(resendSeconds: state.resendSeconds),
      ],
    );
  }
}

class EditLoginButton extends StatelessWidget {
  const EditLoginButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppSemanticColors.textPrimary,
        padding: EdgeInsets.zero,
        alignment: AlignmentDirectional.centerStart,
      ),
      child: Text(
        context.tr('auth.edit_login'),
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: AppSemanticColors.textPrimary),
      ),
    );
  }
}

class CodeResendLine extends StatelessWidget {
  const CodeResendLine({super.key, required this.resendSeconds});

  final int resendSeconds;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: resendSeconds > 0
          ? Text(
              context.tr(
                'auth.resend_in',
                args: <String>[ltrIsolate(waitClock(resendSeconds))],
              ),
              style: Theme.of(context).textTheme.bodyMedium,
            )
          : TextButton(
              onPressed: context.read<SignInCubit>().resendCode,
              child: Text(context.tr('auth.resend')),
            ),
    );
  }
}

String waitClock(int seconds) {
  final String minutes = (seconds ~/ 60).toString();
  final String rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}

void leaveCodePage(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    // A reload on the web leaves no page to return to
    final SignInCubit cubit = context.read<SignInCubit>()..backToLogin();
    context.go(cubit.state.addingEmail ? Routes.addEmail : Routes.authLogin);
  }
}

/// U+2066 and U+2069 isolate English text inside Arabic text
String ltrIsolate(String text) => '\u2066$text\u2069';
