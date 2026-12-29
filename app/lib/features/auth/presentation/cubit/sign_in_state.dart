import 'package:app/core/utils/logins.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:equatable/equatable.dart';

class SignInState extends Equatable {
  const SignInState({
    this.login = '',
    this.addingEmail = false,
    this.code = '',
    this.status = SignInStatus.idle,
    this.errorKey,
    this.showLoginError = false,
    this.resendSeconds = 0,
    this.verificationId,
    this.result,
  });

  /// The email or the username as the server keeps it
  final String login;

  /// The code confirms an email for the person already signed in
  final bool addingEmail;

  final String code;

  final SignInStatus status;

  final String? errorKey;

  final bool showLoginError;

  final int resendSeconds;

  final String? verificationId;

  /// Set once the person is signed in
  final SignInResult? result;

  bool get loginValid =>
      addingEmail ? Logins.isEmail(login) : Logins.isValid(login);

  bool get busy =>
      status == SignInStatus.askingProvider ||
      status == SignInStatus.sendingCode ||
      status == SignInStatus.verifying ||
      status == SignInStatus.verified;

  @override
  List<Object?> get props => signInStateProps(this);
}

enum SignInStatus {
  idle,
  askingProvider,
  sendingCode,
  codeSent,
  verifying,
  verified,
}

List<Object?> signInStateProps(SignInState state) => <Object?>[
  state.login,
  state.addingEmail,
  state.code,
  state.status,
  state.errorKey,
  state.showLoginError,
  state.resendSeconds,
  state.verificationId,
  state.result,
];

extension SignInStateCopy on SignInState {
  SignInState copyWith({
    String? login,
    bool? addingEmail,
    String? code,
    SignInStatus? status,
    String? errorKey,
    bool clearError = false,
    bool? showLoginError,
    int? resendSeconds,
    String? verificationId,
    bool clearVerificationId = false,
    SignInResult? result,
  }) {
    return SignInState(
      login: login ?? this.login,
      addingEmail: addingEmail ?? this.addingEmail,
      code: code ?? this.code,
      status: status ?? this.status,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      showLoginError: showLoginError ?? this.showLoginError,
      resendSeconds: resendSeconds ?? this.resendSeconds,
      verificationId: clearVerificationId
          ? null
          : (verificationId ?? this.verificationId),
      result: result ?? this.result,
    );
  }
}
