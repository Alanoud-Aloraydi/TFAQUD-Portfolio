import 'package:app/features/onboarding/presentation/cubit/onboarding_state.dart';

extension OnboardingStateCopy on OnboardingState {
  OnboardingState copyWith({
    String? firstName,
    String? lastName,
    String? displayName,
    String? username,
    String? phone,
    DateTime? birthDate,
    String? city,
    bool? showErrors,
    OnboardingStatus? status,
    String? errorKey,
    bool clearError = false,
    bool? sessionEnded,
    CareTarget? careTarget,
    bool? patientUsesApp,
    bool clearPatientUsesApp = false,
  }) {
    return OnboardingState(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      phone: phone ?? this.phone,
      birthDate: birthDate ?? this.birthDate,
      city: city ?? this.city,
      showErrors: showErrors ?? this.showErrors,
      status: status ?? this.status,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      sessionEnded: sessionEnded ?? this.sessionEnded,
      careTarget: careTarget ?? this.careTarget,
      patientUsesApp: clearPatientUsesApp
          ? null
          : (patientUsesApp ?? this.patientUsesApp),
    );
  }
}
