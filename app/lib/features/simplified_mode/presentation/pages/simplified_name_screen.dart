import 'package:app/core/navigation/routes.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/loading/loading_note.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/presentation/cubit/account_cubit.dart';
import 'package:app/features/account/presentation/cubit/account_state.dart';
import 'package:app/features/account/presentation/widgets/account_name_fields.dart';
import 'package:app/features/account/presentation/widgets/account_names.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_button.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_page.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SimplifiedNameScreen extends StatefulWidget {
  const SimplifiedNameScreen({super.key});

  @override
  State<SimplifiedNameScreen> createState() => _SimplifiedNameScreenState();
}

class _SimplifiedNameScreenState extends State<SimplifiedNameScreen> {
  final AccountNames _names = AccountNames();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // The account may be read before the listener below exists
    _names.fill(context.read<AccountCubit>().state.account);
  }

  @override
  void dispose() {
    _names.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final bool complete = _names.check();
    setState(() => _saving = complete);
    if (!complete) return;
    final String? error = await context.read<AccountCubit>().saveProfile(
      ProfileChanges(
        firstName: _names.first.text,
        lastName: _names.last.text,
        displayName: _names.display.text,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      context.pop(true);
      return;
    }
    setState(() => _saving = false);
    AppToast.show(context, error, kind: ToastKind.error);
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<AccountCubit, AccountState>(
        listener: (context, state) {
          if (state.sessionEnded) {
            context.go(Routes.auth);
            return;
          }
          _names.fill(state.account);
        },
        builder: (context, state) => SimplifiedPage(
          title: null,
          backKey: 'simplified_mode.close',
          footer: state.status == AccountStatus.ready
              ? SimplifiedButton(
                  label: context.tr('account.save'),
                  tone: SimplifiedButtonTone.leaf,
                  onPressed: _saving ? null : _save,
                )
              : null,
          children: _rows(context, state),
        ),
      );

  List<Widget> _rows(BuildContext context, AccountState state) =>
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
          AccountNameFields(names: _names, onChanged: () => setState(() {})),
          Text(
            context.tr('simplified_mode.display_name_help'),
            style: SimplifiedStyle.text(SimplifiedStyle.caption),
          ),
        ],
      };
}
