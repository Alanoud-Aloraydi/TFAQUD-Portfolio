import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/core/constants/cities/cities.dart';
import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/domain/entities/medical_form.dart';
import 'package:app/features/circles/presentation/cubit/medical_file_edit_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MedicalFileEditCubit extends Cubit<MedicalFileEditState> {
  MedicalFileEditCubit(this._medicalFiles, this.circleId)
    : super(const MedicalFileEditState());

  final MedicalFileUseCase _medicalFiles;

  final String circleId;

  bool endedSession(Failure failure) =>
      failure is UnauthorizedFailure || failure is SessionExpiredFailure;

  bool failed(Failure failure) {
    emit(
      state.copyWith(
        saving: false,
        errorKey: failure.messageKey,
        sessionEnded: endedSession(failure),
      ),
    );
    return false;
  }

  void start(MedicalFile file) => emit(
    MedicalFileEditState(
      status: MedicalFileEditStatus.ready,
      file: file,
      firstName: file.patient.firstName,
      lastName: file.patient.lastName,
      birthDate: file.patient.birthDate,
      city: file.patient.city,
      timeZone: file.patient.timeZone,
      form: MedicalForm.fromProfile(file.profile),
    ),
  );

  Future<void> load() async {
    emit(const MedicalFileEditState());
    final result = await _medicalFiles.getMedicalFile(circleId);
    if (isClosed) return;
    result.when(
      start,
      (Failure failure) => emit(
        MedicalFileEditState(
          status: MedicalFileEditStatus.failure,
          messageKey: failure.messageKey,
          sessionEnded: endedSession(failure),
        ),
      ),
    );
  }

  void firstNameChanged(String value) =>
      emit(state.copyWith(firstName: value, clearError: true));

  void lastNameChanged(String value) =>
      emit(state.copyWith(lastName: value, clearError: true));

  void birthDateChanged(DateTime value) =>
      emit(state.copyWith(birthDate: value, clearError: true));

  void cityChanged(String value) {
    final String? zone = Cities.zoneOf(value);
    emit(
      state.copyWith(
        city: value,
        timeZone: zone,
        clearTimeZone: zone == null,
        clearError: true,
      ),
    );
  }

  void timeZoneChanged(String value) =>
      emit(state.copyWith(timeZone: value, clearError: true));

  void chooseBloodType(String code) => _form(state.form.chooseBloodType(code));

  void toggleCondition(String code) => _form(state.form.toggleCondition(code));

  void conditionOtherChanged(String value) =>
      _form(state.form.withConditionOther(value));

  void toggleNoAllergies() => _form(state.form.toggleNoAllergies());

  void toggleMedication(String code) =>
      _form(state.form.toggleMedication(code));

  void toggleFood(String code) => _form(state.form.toggleFood(code));

  void medicationOtherChanged(String value) =>
      _form(state.form.withMedicationOther(value));

  void foodOtherChanged(String value) => _form(state.form.withFoodOther(value));

  void _form(MedicalForm form) =>
      emit(state.copyWith(form: form, clearError: true));

  Future<bool> save() async {
    final MedicalFile? file = state.file;
    final DateTime? birthDate = state.birthDate;
    final String? city = state.city;
    if (file == null || state.saving) return false;
    if ((state.namesEditable && !state.namesComplete) ||
        birthDate == null ||
        city == null ||
        state.zoneMissing ||
        !state.form.conditionsValid ||
        !state.form.allergiesValid) {
      emit(state.copyWith(showErrors: true));
      return false;
    }
    final MedicalFileChanges changes = MedicalFileChanges(
      state,
      file,
      birthDate: birthDate,
      city: city,
    );
    if (!changes.basicsChanged && !changes.profileChanged) return true;

    emit(state.copyWith(saving: true, showErrors: false, clearError: true));
    MedicalFile saved = file;

    if (changes.basicsChanged) {
      final result = await _medicalFiles.updatePatient(
        circleId,
        changes.update,
      );
      if (isClosed) return false;
      if (result.isError()) return failed(result.tryGetError()!);
      saved = saved.copyWith(patient: changes.patient);
      emit(state.copyWith(file: saved));
      // Kept even when the health answers fail next
      _medicalFiles.medicalFileSaved(circleId, saved);
    }

    if (changes.profileChanged) {
      final result = await _medicalFiles.updateMedicalProfile(
        circleId,
        changes.profile,
      );
      if (isClosed) return false;
      if (result.isError()) return failed(result.tryGetError()!);
      saved = saved.copyWith(profile: result.tryGetSuccess()!);
      _medicalFiles.medicalFileSaved(circleId, saved);
    }

    emit(state.copyWith(file: saved, saving: false));
    return true;
  }
}

class MedicalFileChanges {
  MedicalFileChanges(
    MedicalFileEditState state,
    MedicalFile file, {
    required DateTime birthDate,
    required String city,
  }) : profile = state.form.toProfile() {
    final PatientBasics before = file.patient;
    final bool editNames = state.namesEditable;
    final String firstName = editNames ? state.firstName.trim() : '';
    final String lastName = editNames ? state.lastName.trim() : '';
    final bool cityChanged = city != before.city;
    final String timeZone =
        state.timeZone ?? Cities.zoneOf(city) ?? before.timeZone;
    basicsChanged =
        birthDate != before.birthDate ||
        cityChanged ||
        timeZone != before.timeZone ||
        (editNames &&
            (firstName != before.firstName || lastName != before.lastName));
    profileChanged = profile != file.profile;
    patient = PatientBasics(
      firstName: editNames ? firstName : before.firstName,
      lastName: editNames ? lastName : before.lastName,
      birthDate: birthDate,
      city: city,
      hasAccount: before.hasAccount,
      timeZone: timeZone,
    );
    update = PatientUpdate(
      birthDate: birthDate,
      city: city,
      firstName: editNames ? firstName : null,
      lastName: editNames ? lastName : null,
      timeZone: timeZone,
    );
  }

  final MedicalProfileDraft profile;

  late final PatientBasics patient;

  late final PatientUpdate update;

  late final bool basicsChanged;
  late final bool profileChanged;
}
