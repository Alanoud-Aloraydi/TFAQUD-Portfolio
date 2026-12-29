import 'package:app/core/constants/circle_app_mode.dart';
import 'package:equatable/equatable.dart';

/// Where the app goes when it opens or when a person signs in
enum StartDestination {
  checking,
  unavailable,
  signIn,
  agreement,
  onboarding,
  addEmail,
  simplifiedHome,
  home,
}

typedef PersonName = ({String first, String last});

class SignInResult extends Equatable {
  const SignInResult({
    required this.needsProfile,
    this.needsAgreement = false,
    this.needsEmail = false,
    this.appMode = CircleAppMode.detailed,
    this.name,
  });

  final bool needsProfile;

  /// The person has not agreed to the policy of today
  final bool needsAgreement;

  /// Only an account from before emails has none
  final bool needsEmail;

  final CircleAppMode appMode;

  /// The name Google or Apple gave
  final PersonName? name;

  StartDestination destination({bool emailLater = false}) {
    if (needsAgreement) return StartDestination.agreement;
    if (needsProfile) return StartDestination.onboarding;
    if (needsEmail && !emailLater) return StartDestination.addEmail;
    return appMode == CircleAppMode.simplified
        ? StartDestination.simplifiedHome
        : StartDestination.home;
  }

  @override
  List<Object?> get props => [
    needsProfile,
    needsAgreement,
    needsEmail,
    appMode,
    name,
  ];
}
