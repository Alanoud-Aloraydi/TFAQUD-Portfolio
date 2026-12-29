import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';

class AccountStatusResponse {
  const AccountStatusResponse({
    required this.profileComplete,
    this.appMode = CircleAppMode.detailed,
    this.policyVersion = '',
    this.policyAccepted = true,
    this.hasEmail = true,
  });

  final bool profileComplete;

  /// The version of the policy the server asks for today
  final String policyVersion;

  final bool policyAccepted;

  final bool hasEmail;

  final CircleAppMode appMode;

  factory AccountStatusResponse.fromJson(Object? json) {
    if (json is! Map || json['profile_complete'] is! bool) {
      throw const FormatException('Missing account profile state.');
    }
    final Object? mode = json['app_mode'];
    if (mode != null && mode != 'detailed' && mode != 'simplified') {
      throw const FormatException('Invalid account mode.');
    }
    return AccountStatusResponse(
      profileComplete: json['profile_complete'] as bool,
      appMode: CircleAppMode.parse(mode as String?),
      policyVersion: json['policy_version'] as String? ?? '',
      policyAccepted: json['policy_accepted'] as bool? ?? true,
      hasEmail: !json.containsKey('email') || json['email'] != null,
    );
  }

  SignInResult toEntity({PersonName? name}) => SignInResult(
    needsProfile: !profileComplete,
    needsAgreement: !policyAccepted,
    needsEmail: !hasEmail,
    appMode: appMode,
    name: name,
  );
}
