import 'package:app/core/constants/cities/cities.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/domain/entities/medical_form.dart';
import 'package:equatable/equatable.dart';

class MedicalFileEditState extends Equatable {
  const MedicalFileEditState({
    this.status = MedicalFileEditStatus.loading,
    this.file,
    this.messageKey,
    this.firstName = '',
    this.lastName = '',
    this.birthDate,
    this.city,
    this.timeZone,
    this.form = const MedicalForm(),
    this.showErrors = false,
    this.saving = false,
    this.errorKey,
    this.sessionEnded = false,
  });

  final MedicalFileEditStatus status;
  final MedicalFile? file;

  final String? messageKey;

  final String firstName;
  final String lastName;
  final DateTime? birthDate;
  final String? city;

  final String? timeZone;

  final MedicalForm form;

  final bool showErrors;
  final bool saving;

  final String? errorKey;

  final bool sessionEnded;

  @override
  List<Object?> get props => medicalFileEditProps(this);
}

enum MedicalFileEditStatus { loading, ready, failure }

List<Object?> medicalFileEditProps(MedicalFileEditState state) => <Object?>[
  state.status,
  state.file,
  state.messageKey,
  state.firstName,
  state.lastName,
  state.birthDate,
  state.city,
  state.timeZone,
  state.form,
  state.showErrors,
  state.saving,
  state.errorKey,
  state.sessionEnded,
];

extension MedicalFileEditQuestions on MedicalFileEditState {
  bool get namesEditable => file != null && !file!.patient.hasAccount;

  bool get namesComplete =>
      firstName.trim().isNotEmpty && lastName.trim().isNotEmpty;

  bool get zoneEditable => city != null && Cities.zoneOf(city) == null;

  bool get zoneMissing => zoneEditable && timeZone == null;
}

extension MedicalFileEditCopy on MedicalFileEditState {
  MedicalFileEditState copyWith({
    MedicalFileEditStatus? status,
    MedicalFile? file,
    String? messageKey,
    String? firstName,
    String? lastName,
    DateTime? birthDate,
    String? city,
    String? timeZone,
    MedicalForm? form,
    bool? showErrors,
    bool? saving,
    String? errorKey,
    bool clearError = false,
    bool clearTimeZone = false,
    bool? sessionEnded,
  }) {
    return MedicalFileEditState(
      status: status ?? this.status,
      file: file ?? this.file,
      messageKey: messageKey ?? this.messageKey,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      birthDate: birthDate ?? this.birthDate,
      city: city ?? this.city,
      timeZone: clearTimeZone ? null : (timeZone ?? this.timeZone),
      form: form ?? this.form,
      showErrors: showErrors ?? this.showErrors,
      saving: saving ?? this.saving,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      sessionEnded: sessionEnded ?? this.sessionEnded,
    );
  }
}
