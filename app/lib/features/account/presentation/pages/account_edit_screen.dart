import 'package:app/core/navigation/routes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/arabic_digits.dart';
import 'package:app/core/utils/logins.dart';
import 'package:app/core/utils/saudi_mobile.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/pickers/city_sheet.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/presentation/cubit/account_cubit.dart';
import 'package:app/features/account/presentation/cubit/account_state.dart';
import 'package:app/features/account/presentation/widgets/account_content.dart';
import 'package:app/features/account/presentation/widgets/account_edit_fields.dart';
import 'package:app/features/account/presentation/widgets/account_names.dart';
import 'package:app/features/account/presentation/widgets/delete_dialogs.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class AccountEditScreen extends StatefulWidget {
  const AccountEditScreen({super.key});

  @override
  State<AccountEditScreen> createState() => _AccountEditScreenState();
}

class _AccountEditScreenState extends State<AccountEditScreen> {
  final names = AccountNames();
  final username = TextEditingController();
  final phone = TextEditingController();

  String? city;
  bool filled = false;
  bool saving = false;

  /// The refusal of the username or the phone shown under its field
  String? fieldErrorKey;

  @override
  void dispose() {
    names.dispose();
    username.dispose();
    phone.dispose();
    super.dispose();
  }

  void fill(AccountSummary? account) {
    if (filled || account == null) return;
    names.fill(account);
    username.text = account.username ?? '';
    phone.text = SaudiMobile.group(SaudiMobile.national(account.phoneNumber));
    city = account.city;
    filled = true;
  }

  Future<void> pickCity() async {
    final String? picked = await showCitySheet(context, selected: city);
    if (picked != null && mounted) setState(() => city = picked);
  }

  void refresh() => setState(() => fieldErrorKey = null);

  Future<void> save() async {
    if (saving) return;
    final bool complete = names.check();
    setState(() => saving = complete);
    if (!complete) return;
    final String digits = ArabicDigits.digitsOnly(phone.text);
    final error = await context.read<AccountCubit>().saveProfile(
      ProfileChanges(
        firstName: names.first.text,
        lastName: names.last.text,
        displayName: names.display.text,
        city: city,
        username: Logins.clean(username.text),
        phoneNumber: digits.isEmpty ? '' : SaudiMobile.international(digits),
      ),
    );
    if (!mounted) return;
    if (error == null) {
      context.pop(true);
      return;
    }
    setState(() {
      saving = false;
      fieldErrorKey = error;
    });
    if (AccountEditFields.fieldErrors.contains(error)) return;
    AppToast.show(context, error, kind: ToastKind.error);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: BlocConsumer<AccountCubit, AccountState>(
          listener: (context, state) {
            if (state.sessionEnded) {
              context.go(Routes.auth);
              return;
            }
            fill(state.account);
          },
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AccountEditBar(
                onSave: state.status == AccountStatus.ready && !saving
                    ? save
                    : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (state.status == AccountStatus.loading)
                const Center(child: CircularProgressIndicator())
              else if (state.status == AccountStatus.failure)
                AccountEditFailure(messageKey: state.messageKey)
              else
                Expanded(
                  child: AccountEditFields(
                    names: names,
                    city: city,
                    onCity: pickCity,
                    username: username,
                    phone: phone,
                    email: state.account!.email,
                    errorKey: fieldErrorKey,
                    onChanged: refresh,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class AccountEditFailure extends StatelessWidget {
  const AccountEditFailure({super.key, required this.messageKey});

  final String? messageKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          context.tr(messageKey ?? 'error.unknown'),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: context.read<AccountCubit>().load,
          child: Text(context.tr('auth.retry')),
        ),
      ],
    );
  }
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AccountCubit cubit = context.read<AccountCubit>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          child: BlocConsumer<AccountCubit, AccountState>(
            listenWhen: accountShouldListen,
            listener: (BuildContext context, AccountState state) =>
                accountListen(context, cubit, state),
            builder: (BuildContext context, AccountState state) =>
                accountContent(context, cubit, state),
          ),
        ),
      ),
    );
  }
}

bool accountShouldListen(AccountState before, AccountState after) =>
    (after.sessionEnded && !before.sessionEnded) ||
    (after.signedOut && !before.signedOut) ||
    (after.errorKey != null && after.errorKey != before.errorKey) ||
    (after.noticeKey != null && after.noticeKey != before.noticeKey) ||
    (after.deletePrompt != before.deletePrompt &&
        after.deletePrompt != DeletePrompt.none);

void accountListen(
  BuildContext context,
  AccountCubit cubit,
  AccountState state,
) {
  if (state.sessionEnded || state.signedOut) {
    context.go(Routes.auth);
    return;
  }
  final String? key = state.errorKey ?? state.noticeKey;
  if (key != null) {
    AppToast.show(
      context,
      key,
      kind: state.errorKey != null ? ToastKind.error : ToastKind.success,
    );
    cubit.messagesShown();
  }
  if (state.deletePrompt != DeletePrompt.none) {
    answerDeletePrompt(context, cubit, state.deletePrompt);
  }
}
