import 'package:app/core/utils/text_limits.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('limitCodePoints', () {
    test('keeps text within the limit as it is', () {
      expect(limitCodePoints('ريم', 30), 'ريم');
    });

    test('cuts Arabic text to the limit', () {
      expect(limitCodePoints('عبدالرحمن', 4), 'عبدا');
    });

    test('never splits an emoji into half a surrogate pair', () {
      final String cut = limitCodePoints('a😀b', 2);
      expect(cut, 'a😀');
      expect(cut.runes.length, 2);
    });
  });

  group('CodePointLengthFormatter', () {
    const CodePointLengthFormatter formatter = CodePointLengthFormatter(3);

    TextEditingValue type(String old, String next) =>
        formatter.formatEditUpdate(
          TextEditingValue(text: old),
          TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          ),
        );

    test('lets text within the limit through', () {
      expect(type('ab', 'abc').text, 'abc');
    });

    test('ignores typing once the field is full', () {
      expect(type('abc', 'abcd').text, 'abc');
    });

    test('counts an emoji of several code points as several', () {
      expect(type('', '👨‍👩‍👧').text.runes.length, 3);
    });

    test('cuts a long paste to its start, cursor at the end', () {
      final TextEditingValue value = type('', 'abcdef');
      expect(value.text, 'abc');
      expect(value.selection, const TextSelection.collapsed(offset: 3));
    });
  });
}
