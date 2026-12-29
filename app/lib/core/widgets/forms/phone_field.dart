// Hide the TextDirection of intl that easy_localization exports
import 'package:app/core/utils/arabic_digits.dart';
import 'package:app/core/utils/saudi_mobile.dart';
import 'package:app/core/widgets/forms/field_with_error.dart';
import 'package:app/core/widgets/layout/inset_group.dart';
import 'package:app/core/widgets/layout/inset_text_row.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.showError = false,
    this.error,
    this.label,
    this.autofocus = true,
  });

  final TextEditingController controller;

  final ValueChanged<String> onChanged;

  final bool showError;

  final String? error;

  final String? label;

  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return FieldWithError.reveal(
      error: error,
      child: InsetGroup(
        children: <Widget>[
          InsetTextRow(
            label: label ?? context.tr('auth.phone_label'),
            controller: controller,
            onChanged: onChanged,
            autofocus: autofocus,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            inputFormatters: <TextInputFormatter>[PhoneNumberFormatter()],
            hint: context.tr('auth.phone_example'),
            errorText:
                error ?? (showError ? context.tr('auth.phone_hint') : null),
            ltr: true,
            trailing: Text(
              SaudiMobile.countryCode,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String digits = ArabicDigits.digitsOnly(newValue.text);
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > SaudiMobile.digits) {
      digits = digits.substring(0, SaudiMobile.digits);
    }
    final String text = SaudiMobile.group(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
