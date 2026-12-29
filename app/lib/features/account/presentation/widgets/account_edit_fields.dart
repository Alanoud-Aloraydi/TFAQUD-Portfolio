import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/forms/field_with_error.dart';
import 'package:app/core/widgets/forms/phone_field.dart';
import 'package:app/core/widgets/forms/picker_field.dart';
import 'package:app/core/widgets/forms/username_field.dart';
import 'package:app/core/widgets/layout/info_row.dart';
import 'package:app/core/widgets/layout/inset_text.dart';
import 'package:app/core/widgets/layout/settings_icon_tile.dart';
import 'package:app/features/account/presentation/widgets/account_name_fields.dart';
import 'package:app/features/account/presentation/widgets/account_names.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class AccountEditFields extends StatelessWidget {
  const AccountEditFields({
    super.key,
    required this.names,
    required this.city,
    required this.onCity,
    required this.username,
    required this.phone,
    required this.email,
    required this.errorKey,
    required this.onChanged,
  });

  final AccountNames names;
  final String? city;

  final VoidCallback onCity;
  final TextEditingController username;
  final TextEditingController phone;
  final String? email;

  final String? errorKey;

  /// The messages shown under a field of this page
  static const Set<String> fieldErrors = <String>{
    'account.username_invalid',
    'account.username_taken',
    'auth.phone_hint',
  };

  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountNameFields(names: names, onChanged: onChanged),
          const SizedBox(height: AppSpacing.labelGap),
          InsetText.note(context.tr('account.display_name_help')),
          const SizedBox(height: AppSpacing.lg),
          PickerField(
            label: context.tr('circles.city'),
            hint: context.tr('circles.city_hint'),
            icon: ScheduleIcons.mapPin,
            value: city,
            onTap: onCity,
          ),
          const SizedBox(height: AppSpacing.lg),
          UsernameField(
            controller: username,
            onChanged: (_) => onChanged(),
            error:
                fieldError(context, errorKey, 'account.username_invalid') ??
                fieldError(context, errorKey, 'account.username_taken'),
          ),
          const SizedBox(height: AppSpacing.lg),
          PhoneField(
            controller: phone,
            label: context.tr('account.phone_optional'),
            autofocus: false,
            onChanged: (_) => onChanged(),
            error: fieldError(context, errorKey, 'auth.phone_hint'),
          ),
          const SizedBox(height: AppSpacing.labelGap),
          InsetText.note(context.tr('account.phone_help')),
          if (email case final String email) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            AccountEmailSection(email: email),
          ],
        ],
      ),
    );
  }
}

class AccountEmailSection extends StatelessWidget {
  const AccountEmailSection({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: context.tr('account.email'),
      children: [
        InfoRow(label: context.tr('account.email'), value: email, ltr: true),
      ],
    );
  }
}
