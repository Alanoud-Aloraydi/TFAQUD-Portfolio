/// The email or the username a person is found by
abstract final class Logins {
  static const int usernameLength = 20;
  static const int emailLength = 254;

  // Printable English characters except the at sign as the server accepts
  static final RegExp _email = RegExp(r'^[!-?A-~]+@[!-?A-~]+\.[!-?A-~]+$');
  static final RegExp _username = RegExp(r'^[a-z][a-z0-9_.]{2,19}$');

  // Spaces and the direction marks an Arabic keyboard adds
  static final RegExp _unseen = RegExp(
    '[\\s\u200e\u200f\u202a-\u202e\u2066-\u2069]',
  );

  /// What the person typed as the server keeps it
  static String clean(String typed) {
    final String text = typed.replaceAll(_unseen, '').toLowerCase();
    return text.startsWith('@') ? text.substring(1) : text;
  }

  static bool isEmail(String login) =>
      login.length <= emailLength && _email.hasMatch(login);

  static bool isUsername(String login) => _username.hasMatch(login);

  static bool isValid(String login) => isEmail(login) || isUsername(login);
}
