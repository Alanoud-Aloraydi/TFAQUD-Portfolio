import 'package:app/core/utils/logins.dart';
import 'package:app/core/widgets/forms/field_with_error.dart';
import 'package:app/core/widgets/layout/inset_group.dart';
import 'package:app/core/widgets/layout/inset_text_row.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Takes an email or a username
class LoginField extends StatelessWidget {
  const LoginField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.error,
    this.label,
    this.autofocus = true,
    this.autofillHints,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? error;
  final String? label;
  final bool autofocus;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) => FieldWithError.reveal(
    error: error,
    child: InsetGroup(
      children: <Widget>[
        InsetTextRow(
          label: label ?? context.tr('auth.login_label'),
          controller: controller,
          onChanged: onChanged,
          autofocus: autofocus,
          autofillHints: autofillHints,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          maxLength: Logins.emailLength,
          hint: context.tr('auth.login_example'),
          errorText: error,
          ltr: true,
          labelAbove: true,
        ),
      ],
    ),
  );
}
