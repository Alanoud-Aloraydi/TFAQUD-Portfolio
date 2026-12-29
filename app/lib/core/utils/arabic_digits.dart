import 'package:flutter/services.dart';

abstract class ArabicDigits {
  ArabicDigits._();

  static const String _arabicIndic =
      '\u0660\u0661\u0662\u0663\u0664\u0665\u0666\u0667\u0668\u0669';
  static const String _persian =
      '\u06F0\u06F1\u06F2\u06F3\u06F4\u06F5\u06F6\u06F7\u06F8\u06F9';

  static String toWestern(String input) {
    final StringBuffer out = StringBuffer();
    for (final int rune in input.runes) {
      final String character = String.fromCharCode(rune);
      int index = _arabicIndic.indexOf(character);
      if (index < 0) index = _persian.indexOf(character);
      out.write(index >= 0 ? index.toString() : character);
    }
    return out.toString();
  }

  static String digitsOnly(String input) {
    return toWestern(input).replaceAll(RegExp(r'[^0-9]'), '');
  }

  static String toWesternDecimal(String input) =>
      toWestern(input).replaceAll(RegExp(r'[\u066B,\u060C]'), '.');
}

class WesternDigitsFormatter extends TextInputFormatter {
  const WesternDigitsFormatter({this.decimal = false});

  final bool decimal;

  static const String _separators = '\u066B,\u060C';

  String _convert(String text) {
    final String western = ArabicDigits.toWestern(text);
    if (!decimal) return western;
    final StringBuffer out = StringBuffer();
    for (final int rune in western.runes) {
      final String character = String.fromCharCode(rune);
      out.write(_separators.contains(character) ? '.' : character);
    }
    return out.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String text = _convert(newValue.text);
    if (text == newValue.text) return newValue;
    return newValue.copyWith(text: text);
  }
}
