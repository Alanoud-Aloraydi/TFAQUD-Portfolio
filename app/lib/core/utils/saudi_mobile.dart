abstract final class SaudiMobile {
  static const String countryCode = '+966';

  static const int digits = 9;

  static final RegExp _national = RegExp(r'^5[0-9]{8}$');

  static bool isValid(String national) => _national.hasMatch(national);

  static String international(String national) => '$countryCode$national';

  static String national(String international) =>
      international.startsWith(countryCode)
      ? international.substring(countryCode.length)
      : international;

  static String group(String national) {
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < national.length; i++) {
      if (i == 2 || i == 5) out.write(' ');
      out.write(national[i]);
    }
    return out.toString();
  }

  static String display(String international) =>
      '$countryCode ${group(national(international))}';
}
