import 'package:app/core/navigation/routes.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_cubit.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_state.dart';
import 'package:app/features/auth/presentation/start_route.dart';
import 'package:app/features/auth/presentation/widgets/login_form.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.addingEmail = false});

  /// For a person signed in whose account is from before emails
  final bool addingEmail;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<SignInCubit>().state.login,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final bool sent = await context.read<SignInCubit>().sendCode(
      addingEmail: widget.addingEmail,
    );
    if (!sent || !mounted) return;
    context.push(widget.addingEmail ? Routes.addEmailCode : Routes.authCode);
  }

  Future<void> _signInWith(IdentityProvider provider) async {
    final SignInCubit cubit = context.read<SignInCubit>();
    final bool signedIn = await cubit.signInWith(provider);
    if (signedIn && mounted) goSignedIn(context, cubit.state.result!);
  }

  @override
  Widget build(BuildContext context) {
    return SignInStepFrame(
      child: BlocBuilder<SignInCubit, SignInState>(
        builder: (BuildContext context, SignInState state) {
          return SignInStepColumn(
            form: LoginForm(
              controller: _controller,
              state: state,
              addingEmail: widget.addingEmail,
              onProvider: _signInWith,
            ),
            button: LoginActions(
              sending: state.status == SignInStatus.sendingCode,
              onSend: _send,
              onLater: widget.addingEmail
                  ? () => context.go(Routes.emailLater)
                  : null,
            ),
          );
        },
      ),
    );
  }
}

class LoginActions extends StatelessWidget {
  const LoginActions({
    super.key,
    required this.sending,
    required this.onSend,
    this.onLater,
  });

  final bool sending;
  final VoidCallback onSend;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      PillButton(
        label: context.tr('auth.send_code'),
        isLoading: sending,
        onPressed: onSend,
      ),
      if (onLater != null)
        TextButton(onPressed: onLater, child: Text(context.tr('auth.later'))),
    ],
  );
}
