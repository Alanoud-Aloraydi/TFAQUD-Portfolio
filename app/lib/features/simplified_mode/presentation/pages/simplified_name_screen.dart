import 'package:app/app/router/routers.dart';
import 'package:app/core/widgets/loading/loading_note.dart';
import 'package:app/features/account/presentation/cubit/account_cubit.dart';
import 'package:app/features/account/presentation/cubit/account_state.dart';
import 'package:app/features/account/presentation/pages/account_edit_screen.dart';
import 'package:app/features/account/presentation/widgets/account_name_fields.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_button.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_page.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The names, opened from «الاسم» on the simplified «حسابي»: the account's
/// first, last and display names in the detailed mode's own fields
/// ([AccountNameFields]), and a leaf «حفظ» at the bottom. No title: the
/// fields say what the page is. It saves the way the detailed editor does
/// ([AccountEditFlow]): a name left empty says «هذا الحقل مطلوب» under
/// it, and a save closes the page with true. Needs an [AccountCubit] that
/// reads the account.
class SimplifiedNameScreen extends StatefulWidget {
  const SimplifiedNameScreen({super.key});

  @override
  State<SimplifiedNameScreen> createState() => _SimplifiedNameScreenState();
}

class _SimplifiedNameScreenState extends State<SimplifiedNameScreen>
    with AccountEditFlow<SimplifiedNameScreen> {
  @override
  void initState() {
    super.initState();
    // The account may be read already, before the listener below exists.
    fill(context.read<AccountCubit>().state.account);
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<AccountCubit, AccountState>(
        listener: (context, state) {
          if (state.sessionEnded) {
            context.go(Routes.auth);
            return;
          }
          fill(state.account);
        },
        builder: (context, state) => SimplifiedPage(
          title: null,
          backKey: 'simplified_mode.close',
          footer: state.status == AccountStatus.ready
              ? SimplifiedButton(
                  label: context.tr('account.save'),
                  tone: SimplifiedButtonTone.leaf,
                  onPressed: saving ? null : save,
                )
              : null,
          children: simplifiedNameRows(context, state),
        ),
      );

  /// The three names once the account is read; a spinner before, and the
  /// reason with «حاول مرة أخرى» when it could not be read.
  List<Widget> simplifiedNameRows(BuildContext context, AccountState state) =>
      switch (state.status) {
        AccountStatus.loading => const <Widget>[LoadingNote()],
        AccountStatus.failure => <Widget>[
          Text(
            context.tr(state.messageKey ?? 'error.unknown'),
            style: SimplifiedStyle.text(SimplifiedStyle.body),
          ),
          SimplifiedButton(
            label: context.tr('simplified_mode.try_again'),
            onPressed: context.read<AccountCubit>().load,
          ),
        ],
        AccountStatus.ready => <Widget>[
          AccountNameFields(
            first: first,
            last: last,
            display: display,
            requiredError: requiredError,
            onChanged: refresh,
          ),
          Text(
            // One circle: «دائرتك», where the detailed mode says «دوائرك».
            context.tr('simplified_mode.display_name_help'),
            style: SimplifiedStyle.text(SimplifiedStyle.caption),
          ),
        ],
      };
}
