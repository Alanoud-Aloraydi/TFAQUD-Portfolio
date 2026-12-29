import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/localization/calendar_texts.dart';
import 'package:app/core/utils/legal_page.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/saudi_mobile.dart';
import 'package:app/core/widgets/calendar_scope.dart';
import 'package:app/core/widgets/layout/action_row.dart';
import 'package:app/core/widgets/layout/info_row.dart';
import 'package:app/core/widgets/layout/inset_text.dart';
import 'package:app/core/widgets/layout/section_title.dart';
import 'package:app/core/widgets/layout/settings_icon_tile.dart';
import 'package:app/core/widgets/navigation/glass_segmented_control.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/account/presentation/cubit/account_cubit.dart';
import 'package:app/features/account/presentation/cubit/account_state.dart';
import 'package:app/features/account/presentation/widgets/account_calendar_sync_card.dart';
import 'package:app/features/account/presentation/widgets/account_photo_button.dart';
import 'package:app/features/auth/presentation/widgets/sign_out_row.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/features/reminders/presentation/widgets/notifications_card.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

List<Widget> accountSections(
  BuildContext context, {
  required AccountCubit cubit,
  required AccountState state,
  required AccountSummary account,
}) => <Widget>[
  AccountProfileHeader(account: account, onPhotoSaved: cubit.load),
  const SizedBox(height: AppSpacing.xl),
  accountDataSection(context, account),
  const SizedBox(height: AppSpacing.xl),
  const AccountCalendarCard(),
  const SizedBox(height: AppSpacing.xl),
  const NotificationsCard(),
  if (state.circles.isNotEmpty) ...<Widget>[
    const SizedBox(height: AppSpacing.xl),
    AccountCalendarSyncCard(circles: state.circles),
  ],
  if (state.sent.isNotEmpty) ...<Widget>[
    const SizedBox(height: AppSpacing.xl),
    accountAwaitingSection(context, cubit: cubit, sent: state.sent),
  ],
  const SizedBox(height: AppSpacing.md),
  InsetText.note(context.tr('account.medical_note')),
  const SizedBox(height: AppSpacing.xl),
  accountLegalCard(context),
  const SizedBox(height: AppSpacing.md),
  InsetText.note(context.tr('legal.disclaimer')),
  const SizedBox(height: AppSpacing.xl),
  accountActionsCard(context, cubit: cubit, deleting: state.deleting),
];

Widget accountLegalCard(BuildContext context) => SettingsCard(
  children: <Widget>[
    ActionRow(
      label: context.tr('legal.support'),
      onPressed: LegalPage.support.open,
    ),
    ActionRow(
      label: context.tr('legal.privacy'),
      onPressed: LegalPage.privacy.open,
    ),
    ActionRow(
      label: context.tr('legal.terms'),
      onPressed: LegalPage.terms.open,
    ),
  ],
);

Widget accountDataSection(BuildContext context, AccountSummary account) {
  return SettingsSection(
    title: context.tr('account.my_data'),
    children: <Widget>[
      InfoRow(
        label: context.tr('account.display_name'),
        value: account.displayName,
      ),
      InfoRow(label: context.tr('account.full_name'), value: account.fullName),
      if (account.city case final String city)
        InfoRow(label: context.tr('circles.city'), value: city),
      if (account.username case final String username)
        InfoRow(
          label: context.tr('account.username'),
          value: username,
          ltr: true,
        ),
      if (account.email case final String email)
        InfoRow(label: context.tr('account.email'), value: email, ltr: true),
      if (account.phoneNumber.isNotEmpty)
        InfoRow(
          label: context.tr('account.phone'),
          value: SaudiMobile.display(account.phoneNumber),
          ltr: true,
        ),
    ],
  );
}

Widget accountActionsCard(
  BuildContext context, {
  required AccountCubit cubit,
  required bool deleting,
}) {
  return SettingsCard(
    children: <Widget>[
      const SignOutRow(),
      ActionRow(
        label: context.tr('account.delete_account'),
        color: AppSemanticColors.statusError,
        busy: deleting,
        onPressed: cubit.startDelete,
      ),
    ],
  );
}

class AccountCalendarCard extends StatelessWidget {
  const AccountCalendarCard({super.key});

  @override
  Widget build(BuildContext context) {
    final DateCalendar chosen = CalendarScope.of(context);
    final DateTime today = PatientClockScope.of(context).today();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionTitle(context.tr('calendar.title')),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: GlassSegmentedControl<DateCalendar>(
                segments: <DateCalendar, String>{
                  DateCalendar.hijri: context.tr('calendar.hijri'),
                  DateCalendar.gregorian: context.tr('calendar.gregorian'),
                },
                selected: chosen,
                onChanged: AppCalendar.choose,
              ),
            ),
          ],
        ),
        InsetText.note(
          context.tr(
            'calendar.note.${chosen.name}',
            args: <String>[
              context.tr('common.weekdays.${today.weekday}'),
              calendarDate(context, today),
            ],
          ),
        ),
      ],
    );
  }
}

class AccountProfileHeader extends StatelessWidget {
  const AccountProfileHeader({
    required this.account,
    required this.onPhotoSaved,
    super.key,
  });

  final AccountSummary account;

  final VoidCallback onPhotoSaved;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String shown = account.displayName.isNotEmpty
        ? account.displayName
        : account.fullName;
    return Column(
      children: <Widget>[
        AccountPhotoButton(
          name: shown,
          avatarCode: account.avatarCode,
          onSaved: onPhotoSaved,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(account.fullName, style: text.titleLarge),
        Text(
          account.login,
          textDirection: TextDirection.ltr,
          style: text.bodySmall?.copyWith(color: context.tokens.textSecondary),
        ),
      ],
    );
  }
}
