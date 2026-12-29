import 'package:app/core/utils/logins.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Logins', () {
    test('cleans what the person types as the server keeps it', () {
      expect(Logins.clean(' Lina@Example.com '), 'lina@example.com');
      expect(Logins.clean('@Lina_90'), 'lina_90');
      expect(Logins.clean('\u200flina\u200e_90 '), 'lina_90');
    });

    test('an email has a name, a domain and only English characters', () {
      for (final String good in <String>['a@b.co', 'x.y+z@mail.example.sa']) {
        expect(Logins.isEmail(good), isTrue, reason: good);
      }
      final String long = '${'a' * 250}@b.co';
      for (final String bad in <String>['a@b', '@b.co', 'لينا@b.co', long]) {
        expect(Logins.isEmail(bad), isFalse, reason: bad);
      }
    });

    test('a username starts with a letter and has 3 to 20 characters', () {
      for (final String good in <String>['abc', 'lina_90', 'a' * 20]) {
        expect(Logins.isUsername(good), isTrue, reason: good);
      }
      for (final String bad in <String>['ab', '9lina', 'لينا', 'a' * 21]) {
        expect(Logins.isUsername(bad), isFalse, reason: bad);
      }
    });
  });
}
