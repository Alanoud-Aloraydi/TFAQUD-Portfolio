import 'dart:convert';

import 'package:app/features/auth/data/datasources/identity_prompt.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

const Map<String, String> _allSet = <String, String>{
  'GOOGLE_CLIENT_ID': 'web',
  'GOOGLE_IOS_CLIENT_ID': 'ios',
  'APPLE_SIGN_IN': 'true',
};

String _token(Map<String, Object?> claims) {
  final String body = base64Url.encode(utf8.encode(jsonEncode(claims)));
  return 'head.${body.replaceAll('=', '')}.signature';
}

void main() {
  group('the providers a build offers', () {
    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      dotenv.clean();
    });

    Set<IdentityProvider> offered(
      TargetPlatform platform, {
      Set<String> without = const <String>{},
    }) {
      debugDefaultTargetPlatformOverride = platform;
      dotenv.loadFromString(
        envString: <String>[
          for (final MapEntry<String, String> setting in _allSet.entries)
            if (!without.contains(setting.key))
              '${setting.key}=${setting.value}',
        ].join('\n'),
        isOptional: true,
      );
      return IdentityPrompt().providers;
    }

    test('Android offers Google only', () {
      expect(offered(TargetPlatform.android), <IdentityProvider>{
        IdentityProvider.google,
      });
    });

    test('an iPhone offers Apple before Google', () {
      expect(offered(TargetPlatform.iOS).toList(), <IdentityProvider>[
        IdentityProvider.apple,
        IdentityProvider.google,
      ]);
    });

    test('an iPhone never offers Google without Apple', () {
      expect(
        offered(TargetPlatform.iOS, without: <String>{'APPLE_SIGN_IN'}),
        isEmpty,
      );
    });

    test('a build with no settings offers none', () {
      expect(
        offered(TargetPlatform.android, without: _allSet.keys.toSet()),
        isEmpty,
      );
    });
  });

  group('the name in a Google token', () {
    test('is read in any language', () {
      expect(
        nameInToken(
          _token(<String, Object?>{
            'given_name': 'لينا',
            'family_name': 'سالم',
          }),
        ),
        (first: 'لينا', last: 'سالم'),
      );
    });

    test('is nothing when the token has none or cannot be read', () {
      expect(nameInToken(_token(const <String, Object?>{})), isNull);
      expect(nameInToken('broken'), isNull);
      expect(nameInToken('a.%%%.c'), isNull);
    });
  });
}
