import 'package:app/core/utils/arabic_digits.dart';
import 'package:app/core/utils/text_limits.dart';
import 'package:app/core/widgets/forms/tap_to_focus.dart';
import 'package:app/core/widgets/layout/inset_field_row.dart';
import 'package:app/core/widgets/layout/inset_text.dart';
import 'package:app/core/widgets/layout/inset_text_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class InsetTextRow extends StatelessWidget {
  const InsetTextRow({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.focusNode,
    this.hint,
    this.errorText,
    this.keyboardType,
    this.inputFormatters,
    this.maxLength,
    this.maxLines = 1,
    this.textInputAction = TextInputAction.next,
    this.trailing,
    this.autofocus = false,
    this.ltr = false,
    this.autofillHints,
    this.labelAbove = false,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  final String? hint;
  final String? errorText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  final int? maxLength;
  final int maxLines;
  final TextInputAction textInputAction;

  final Widget? trailing;
  final bool autofocus;

  /// For digits and English text
  final bool ltr;

  final Iterable<String>? autofillHints;
  final bool labelAbove;

  @override
  Widget build(BuildContext context) => TapToFocus(
    focusNode: focusNode,
    builder: (FocusNode node) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InsetTextLine(
          label: label,
          multiline: maxLines > 1,
          labelAbove: labelAbove,
          trailing: trailing,
          field: InsetTextField(
            controller: controller,
            focusNode: node,
            autofocus: autofocus,
            onChanged: onChanged,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            maxLines: maxLines,
            inputFormatters: inputFormatters,
            maxLength: maxLength,
            hint: hint,
            ltr: ltr,
            autofillHints: autofillHints,
          ),
        ),
        if (errorText != null) InsetRowError(errorText!),
      ],
    ),
  );
}

class InsetTextField extends StatelessWidget {
  const InsetTextField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.autofocus,
    required this.maxLines,
    required this.textInputAction,
    this.focusNode,
    this.hint,
    this.keyboardType,
    this.inputFormatters,
    this.maxLength,
    this.ltr = false,
    this.autofillHints,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool autofocus;
  final int maxLines;

  final TextInputAction textInputAction;
  final FocusNode? focusNode;
  final String? hint;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;

  /// For digits and English text
  final bool ltr;

  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      onChanged: onChanged,
      keyboardType: keyboardType,
      textInputAction: maxLines > 1 ? TextInputAction.newline : textInputAction,
      maxLines: maxLines,
      minLines: 1,
      textAlign: ltr ? TextAlign.left : TextAlign.start,
      textDirection: ltr ? TextDirection.ltr : null,
      // The keyboard would correct an email or a username
      autocorrect: !ltr,
      enableSuggestions: !ltr,
      autofillHints: autofillHints,
      style: text.bodyLarge,
      inputFormatters: <TextInputFormatter>[
        // Convert Arabic digits before the formatter that keeps English digits
        WesternDigitsFormatter(decimal: keyboardType?.decimal ?? false),
        ...?inputFormatters,
        // Counted in code points as the server counts
        if (maxLength != null) CodePointLengthFormatter(maxLength!),
      ],
      decoration: insetFieldDecoration(text, hint),
    );
  }
}
