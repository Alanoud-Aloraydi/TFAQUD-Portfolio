import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/logins.dart';
import 'package:app/core/widgets/forms/field_with_error.dart';
import 'package:app/core/widgets/layout/inset_group.dart';
import 'package:app/core/widgets/layout/inset_text.dart';
import 'package:app/core/widgets/layout/inset_text_row.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class UsernameField extends StatelessWidget {
  const UsernameField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.error,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) => FieldWithError.reveal(
    error: error,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InsetGroup(
          children: <Widget>[
            InsetTextRow(
              label: context.tr('account.username'),
              controller: controller,
              onChanged: onChanged,
              maxLength: Logins.usernameLength,
              hint: context.tr('account.username_example'),
              errorText: error,
              ltr: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.labelGap),
        InsetText.note(context.tr('account.username_help')),
      ],
    ),
  );
}
