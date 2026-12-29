import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/logins.dart';
import 'package:app/core/utils/saudi_mobile.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/domain/usecases/profile_use_case.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:app/features/onboarding/presentation/cubit/onboarding_saving.dart';

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit(this._profile) : super(const OnboardingState());

  final ProfileUseCase _profile;

  void firstNameChanged(String value) {
    emit(state.copyWith(firstName: value, clearError: true));
  }

  void lastNameChanged(String value) {
    emit(state.copyWith(lastName: value, clearError: true));
  }

  void displayNameChanged(String value) {
    emit(state.copyWith(displayName: value, clearError: true));
  }

  void usernameChanged(String typed) {
    emit(state.copyWith(username: Logins.clean(typed), clearError: true));
  }

  void phoneChanged(String digits) {
    emit(state.copyWith(phone: digits, clearError: true));
  }

  void birthDateChanged(DateTime value) {
    emit(state.copyWith(birthDate: value, clearError: true));
  }

  void cityChanged(String value) {
    emit(state.copyWith(city: value, clearError: true));
  }

  Future<bool> saveProfile() async {
    if (state.status == OnboardingStatus.saving) return false;
    if (!state.isProfileValid) {
      emit(state.copyWith(showErrors: true));
      return false;
    }
    emit(state.copyWith(status: OnboardingStatus.saving, clearError: true));
    final result = await _profile.saveProfile(
      ProfileChanges(
        firstName: state.firstName.trim(),
        lastName: state.lastName.trim(),
        displayName: state.displayName.trim(),
        birthDate: state.birthDate,
        city: state.city,
        username: state.username,
        phoneNumber: state.phone.isEmpty
            ? null
            : SaudiMobile.international(state.phone),
      ),
    );
    if (isClosed) return false;
    return result.when(
      (_) {
        emit(state.copyWith(status: OnboardingStatus.idle));
        return true;
      },
      (Failure failure) {
        final bool ended =
            failure is UnauthorizedFailure || failure is SessionExpiredFailure;
        emit(
          state.copyWith(
            status: OnboardingStatus.idle,
            errorKey: ended ? null : failure.messageKey,
            sessionEnded: ended,
          ),
        );
        return false;
      },
    );
  }

  void selectCareTarget(CareTarget target) {
    emit(
      state.copyWith(
        careTarget: target,
        clearPatientUsesApp: target == CareTarget.self,
      ),
    );
  }

  void selectPatientUsesApp({required bool usesApp}) {
    emit(state.copyWith(patientUsesApp: usesApp));
  }
}
