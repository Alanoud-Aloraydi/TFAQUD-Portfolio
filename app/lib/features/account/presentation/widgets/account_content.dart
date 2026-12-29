import 'package:app/core/navigation/routes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/edit_action.dart';
import 'package:app/core/widgets/layout/content_switcher.dart';
import 'package:app/core/widgets/layout/logo_refresh.dart';
import 'package:app/core/widgets/layout/step_header.dart';
import 'package:app/features/account/presentation/cubit/account_cubit.dart';
import 'package:app/features/account/presentation/cubit/account_state.dart';
import 'package:app/features/account/presentation/widgets/account_name_fields.dart';
import 'package:app/features/account/presentation/widgets/account_sections.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

Widget accountContent(
  BuildContext context,
  AccountCubit cubit,
  AccountState state,
) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      StepHeader(
        title: context.tr('account.title'),
        onClose: context.canPop()
            ? () => context.pop()
            : () => context.go(Routes.today),
        trailing: state.status == AccountStatus.ready
            ? EditAction(
                tooltip: context.tr('account.edit'),
                onPressed: () => _edit(context, cubit),
              )
            : null,
      ),
      const SizedBox(height: AppSpacing.lg),
      Expanded(
        child: ContentSwitcher(
          stateKey: state.status,
          child: accountBody(context, cubit, state),
        ),
      ),
    ],
  );
}

Future<void> _edit(BuildContext context, AccountCubit cubit) async {
  final saved = await context.push<bool>(Routes.accountEdit);
  if (saved == true && !cubit.isClosed) await cubit.load();
}

class AccountEditBar extends StatelessWidget {
  const AccountEditBar({super.key, required this.onSave});

  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TextButton(
          onPressed: () => context.pop(),
          child: Text(context.tr('common.cancel')),
        ),
        Expanded(
          child: Text(
            context.tr('account.edit_title'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        FilledButton(
          onPressed: onSave,
          child: Text(context.tr('account.save')),
        ),
      ],
    );
  }
}

Widget accountBody(
  BuildContext context,
  AccountCubit cubit,
  AccountState state,
) {
  switch (state.status) {
    case AccountStatus.loading:
      return const AccountSkeleton();
    case AccountStatus.failure:
      return _failure(context, cubit, state);
    case AccountStatus.ready:
      return accountReadyView(context, cubit, state, state.account!);
  }
}

Widget _failure(BuildContext context, AccountCubit cubit, AccountState state) {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          context.tr(state.messageKey ?? 'error.unknown'),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: cubit.load,
          child: Text(context.tr('auth.retry')),
        ),
      ],
    ),
  );
}

Widget accountReadyView(
  BuildContext context,
  AccountCubit cubit,
  AccountState state,
  AccountSummary account,
) {
  return LogoRefresh(
    onRefresh: cubit.load,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: accountSections(
        context,
        cubit: cubit,
        state: state,
        account: account,
      ),
    ),
  );
}
