import 'package:app/features/auth/data/models/account_status_response.dart';

class VerifyCodeResponse {
  const VerifyCodeResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.account,
  });

  final String accessToken;
  final String refreshToken;

  final AccountStatusResponse account;

  factory VerifyCodeResponse.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('verify-code answered without an object.');
    }
    final Object? access = json['access_token'];
    final Object? refresh = json['refresh_token'];
    final AccountStatusResponse account = AccountStatusResponse.fromJson(
      json['account'],
    );
    if (access is! String ||
        access.isEmpty ||
        refresh is! String ||
        refresh.isEmpty) {
      throw const FormatException('verify-code answered without its fields.');
    }
    return VerifyCodeResponse(
      accessToken: access,
      refreshToken: refresh,
      account: account,
    );
  }
}
