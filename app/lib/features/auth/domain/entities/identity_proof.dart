import 'package:app/features/auth/domain/entities/sign_in_result.dart';

enum IdentityProvider { apple, google }

/// What Google or Apple hands over for the server to check
class IdentityProof {
  const IdentityProof({
    required this.provider,
    required this.idToken,
    this.authorizationCode,
    this.name,
  });

  final IdentityProvider provider;
  final String idToken;

  /// Only Apple sends one
  final String? authorizationCode;

  final PersonName? name;
}
