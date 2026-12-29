import 'package:app/core/utils/logins.dart';
import 'package:app/core/utils/saudi_mobile.dart';
import 'package:equatable/equatable.dart';

export 'package:app/features/onboarding/presentation/cubit/onboarding_saving.dart';

class OnboardingState extends Equatable {
  const OnboardingState({
    this.firstName = '',
    this.lastName = '',
    this.displayName = '',
    this.username = '',
    this.phone = '',
    this.birthDate,
    this.city,
    this.showErrors = false,
    this.status = OnboardingStatus.idle,
    this.errorKey,
    this.sessionEnded = false,
    this.careTarget,
    this.patientUsesApp,
  });

  final String firstName;
  final String lastName;
  final String displayName;

  /// The username as the server keeps it
  final String username;

  /// The digits after the country code or nothing
  final String phone;

  final DateTime? birthDate;
  final String? city;

  final bool showErrors;

  final OnboardingStatus status;

  final String? errorKey;

  final bool sessionEnded;

  final CareTarget? careTarget;

  final bool? patientUsesApp;

  bool get usernameValid => Logins.isUsername(username);

  bool get phoneValid => phone.isEmpty || SaudiMobile.isValid(phone);

  bool get isProfileValid =>
      firstName.trim().isNotEmpty &&
      lastName.trim().isNotEmpty &&
      displayName.trim().isNotEmpty &&
      usernameValid &&
      phoneValid &&
      birthDate != null &&
      city != null;

  bool get canContinueStart =>
      careTarget == CareTarget.self ||
      (careTarget == CareTarget.other && patientUsesApp != null);

  @override
  List<Object?> get props => onboardingStateProps(this);
}

enum OnboardingStatus { idle, saving }

enum CareTarget { self, other }

List<Object?> onboardingStateProps(OnboardingState state) => <Object?>[
  state.firstName,
  state.lastName,
  state.displayName,
  state.username,
  state.phone,
  state.birthDate,
  state.city,
  state.showErrors,
  state.status,
  state.errorKey,
  state.sessionEnded,
  state.careTarget,
  state.patientUsesApp,
];
