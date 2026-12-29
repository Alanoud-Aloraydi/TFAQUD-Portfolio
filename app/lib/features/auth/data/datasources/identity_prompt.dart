import 'dart:convert';

import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// Google or Apple did not vouch for the person
class IdentityException implements Exception {
  const IdentityException(this.reason);

  final String reason;

  @override
  String toString() => 'IdentityException: $reason';
}

abstract class BaseIdentityPrompt {
  /// The providers this build is set up for
  Set<IdentityProvider> get providers;

  /// Null when the person closes the sheet
  Future<IdentityProof?> ask(IdentityProvider provider);
}

class IdentityPrompt implements BaseIdentityPrompt {
  Future<void>? _googleReady;

  static bool get _iPhone =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static String? _setting(String name) {
    final String value = dotenv.env[name]?.trim() ?? '';
    return value.isEmpty ? null : value;
  }

  static String? get _googleServer => _setting('GOOGLE_CLIENT_ID');
  static String? get _googleIPhone => _setting('GOOGLE_IOS_CLIENT_ID');

  @override
  Set<IdentityProvider> get providers {
    if (_android) {
      return <IdentityProvider>{
        if (_googleServer != null) IdentityProvider.google,
      };
    }
    // The App Store accepts Google only next to the Apple button
    if (!_iPhone || _setting('APPLE_SIGN_IN') != 'true') {
      return const <IdentityProvider>{};
    }
    return <IdentityProvider>{
      IdentityProvider.apple,
      if (_googleServer != null && _googleIPhone != null)
        IdentityProvider.google,
    };
  }

  @override
  Future<IdentityProof?> ask(IdentityProvider provider) => switch (provider) {
    IdentityProvider.apple => _askApple(),
    IdentityProvider.google => _askGoogle(),
  };

  Future<IdentityProof?> _askGoogle() async {
    final GoogleSignIn google = GoogleSignIn.instance;
    try {
      await (_googleReady ??= google.initialize(
        clientId: _iPhone ? _googleIPhone : null,
        serverClientId: _googleServer,
      ));
      final GoogleSignInAccount account = await google.authenticate();
      final String? token = account.authentication.idToken;
      // The next sign-in asks again which account to use
      await google.signOut();
      if (token == null) throw const IdentityException('no Google token');
      return IdentityProof(
        provider: IdentityProvider.google,
        idToken: token,
        name: nameInToken(token),
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw IdentityException('Google ${error.code.name}');
    }
  }

  Future<IdentityProof?> _askApple() async {
    try {
      final AuthorizationCredentialAppleID person =
          await SignInWithApple.getAppleIDCredential(
            scopes: const <AppleIDAuthorizationScopes>[
              AppleIDAuthorizationScopes.email,
              AppleIDAuthorizationScopes.fullName,
            ],
          );
      final String? token = person.identityToken;
      if (token == null) throw const IdentityException('no Apple token');
      return IdentityProof(
        provider: IdentityProvider.apple,
        idToken: token,
        authorizationCode: person.authorizationCode,
        name: _name(person.givenName, person.familyName),
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      throw IdentityException('Apple ${error.code.name}');
    } on SignInWithAppleException {
      throw const IdentityException('Apple is not available');
    }
  }
}

PersonName? _name(Object? first, Object? last) {
  final String given = first is String ? first.trim() : '';
  final String family = last is String ? last.trim() : '';
  if (given.isEmpty && family.isEmpty) return null;
  return (first: given, last: family);
}

/// The name in a Google ID token whose signature the server checks
@visibleForTesting
PersonName? nameInToken(String idToken) {
  try {
    final String body = base64Url.normalize(idToken.split('.')[1]);
    final Object? claims = jsonDecode(utf8.decode(base64Url.decode(body)));
    if (claims is! Map) return null;
    return _name(claims['given_name'], claims['family_name']);
  } on FormatException {
    return null;
  } on RangeError {
    return null;
  }
}
