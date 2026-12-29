import 'package:flutter/services.dart';

String limitCodePoints(String value, int max) {
  final Runes runes = value.runes;
  if (runes.length <= max) return value;
  return String.fromCharCodes(runes.take(max));
}

class CodePointLengthFormatter extends TextInputFormatter {
  const CodePointLengthFormatter(this.maxLength);

  final int maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.runes.length <= maxLength) return newValue;
    if (oldValue.text.runes.length >= maxLength) return oldValue;
    final String cut = limitCodePoints(newValue.text, maxLength);
    return TextEditingValue(
      text: cut,
      selection: TextSelection.collapsed(offset: cut.length),
    );
  }
}
