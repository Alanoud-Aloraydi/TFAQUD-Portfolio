import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/arabic_digits.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class OtpField extends StatefulWidget {
  const OtpField({
    super.key,
    required this.length,
    required this.value,
    required this.onChanged,
    this.onCompleted,
    this.hasError = false,
  });

  final int length;

  final String value;
  final ValueChanged<String> onChanged;

  final ValueChanged<String>? onCompleted;

  final bool hasError;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: 64,
        child: Stack(
          children: <Widget>[
            OtpBoxes(
              length: widget.length,
              value: widget.value,
              focused: focus.hasFocus,
              hasError: widget.hasError,
            ),
            Positioned.fill(
              child: OtpHiddenField(
                controller: controller,
                focus: focus,
                length: widget.length,
                onChanged: entered,
              ),
            ),
          ],
        ),
      ),
    );
  }

  late final TextEditingController controller = TextEditingController(
    text: widget.value,
  );
  final FocusNode focus = FocusNode();

  @override
  void initState() {
    super.initState();
    focus.addListener(_onFocusChanged);
  }

  void _onFocusChanged() => setState(() {});

  @override
  void didUpdateWidget(OtpField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller.text != widget.value) {
      controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    focus.removeListener(_onFocusChanged);
    focus.dispose();
    controller.dispose();
    super.dispose();
  }

  void entered(String digits) {
    widget.onChanged(digits);
    if (digits.length == widget.length) widget.onCompleted?.call(digits);
  }
}

class OtpHiddenField extends StatelessWidget {
  const OtpHiddenField({
    super.key,
    required this.controller,
    required this.focus,
    required this.length,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final int length;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focus,
      autofocus: true,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      autofillHints: const <String>[AutofillHints.oneTimeCode],
      showCursor: false,
      enableInteractiveSelection: false,
      style: const TextStyle(color: AppSemanticColors.transparent),
      cursorColor: AppSemanticColors.transparent,
      inputFormatters: <TextInputFormatter>[OtpDigitsFormatter(length)],
      onChanged: onChanged,
      decoration: const InputDecoration(
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        counterText: '',
      ),
    );
  }
}

class OtpDigitsFormatter extends TextInputFormatter {
  OtpDigitsFormatter(this.length);

  final int length;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String digits = ArabicDigits.digitsOnly(newValue.text);
    if (digits.length > length) digits = digits.substring(0, length);
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}

class OtpBoxes extends StatelessWidget {
  const OtpBoxes({
    super.key,
    required this.length,
    required this.value,
    required this.focused,
    required this.hasError,
  });

  final int length;
  final String value;
  final bool focused;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final TextStyle? digitStyle = Theme.of(context).textTheme.headlineMedium;
    final int filled = value.length;
    final int active = filled < length ? filled : length - 1;
    return Row(
      children: <Widget>[
        for (int i = 0; i < length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: OtpBox(
              digit: i < filled ? value[i] : '',
              isActive: focused && i == active,
              hasError: hasError,
              style: digitStyle,
            ),
          ),
        ],
      ],
    );
  }
}

class OtpBox extends StatelessWidget {
  const OtpBox({
    super.key,
    required this.digit,
    required this.isActive,
    required this.hasError,
    required this.style,
  });

  final String digit;
  final bool isActive;
  final bool hasError;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final Color border = hasError
        ? AppSemanticColors.statusError
        : (isActive ? context.tokens.focus : context.tokens.borderControl);
    return AnimatedContainer(
      duration: AppMotion.fieldFeedback,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppSemanticColors.surfaceContent,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(
          color: border,
          width: (isActive || hasError) ? 2 : 1,
        ),
      ),
      child: Text(digit, style: style),
    );
  }
}
