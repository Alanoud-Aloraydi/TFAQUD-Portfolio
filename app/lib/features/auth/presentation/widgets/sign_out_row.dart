import 'package:app/core/navigation/routes.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/layout/action_row.dart';
import 'package:app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app/features/auth/presentation/widgets/sign_out_alert.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Tokens are removed from the phone even when the server is unreachable
class SignOutRow extends StatelessWidget {
  const SignOutRow({super.key, this.inCard = true});

  /// False for a button on its own under another
  final bool inCard;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (BuildContext context, AuthState state) {
        if (state is AuthErrorState) {
          AppToast.show(context, state.messageKey, kind: ToastKind.error);
        }
        if (state is AuthSignedOutState) {
          if (!state.serverConfirmed) {
            AppToast.show(
              context,
              'auth.sign_out_local_only',
              kind: ToastKind.error,
            );
          }
          context.go(Routes.auth);
        }
      },
      builder: (BuildContext context, AuthState state) {
        if (!inCard) {
          return TextButton(
            onPressed: state is AuthLoadingState
                ? null
                : () => _signOut(context),
            style: TextButton.styleFrom(
              foregroundColor: AppSemanticColors.statusError,
            ),
            child: Text(context.tr('auth.sign_out')),
          );
        }
        return ActionRow(
          label: context.tr('auth.sign_out'),
          color: AppSemanticColors.statusError,
          busy: state is AuthLoadingState,
          onPressed: () => _signOut(context),
        );
      },
    );
  }

  Future<void> _signOut(BuildContext context) async {
    if (await askSignOutConfirmation(context) != true) return;
    if (!context.mounted) return;
    await context.read<AuthCubit>().signOut();
  }
}
