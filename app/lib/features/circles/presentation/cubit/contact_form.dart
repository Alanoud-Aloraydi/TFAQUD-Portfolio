import 'package:app/core/utils/saudi_mobile.dart';
import 'package:app/features/circles/domain/entities/medical_options.dart';
import 'package:equatable/equatable.dart';

class ContactForm extends Equatable {
  const ContactForm({
    this.contactId,
    this.relation,
    this.relationOther = '',
    this.name = '',
    this.phone = '',
    this.showErrors = false,
    this.saving = false,
    this.errorKey,
  });

  final String? contactId;

  final String? relation;
  final String relationOther;
  final String name;

  final String phone;

  final bool showErrors;
  final bool saving;

  final String? errorKey;

  bool get isNew => contactId == null;

  bool get relationAnswered =>
      relation != null &&
      (relation != MedicalOptions.other || relationOther.trim().isNotEmpty);

  bool get relationOtherMissing =>
      showErrors && relation == MedicalOptions.other && !relationAnswered;

  bool get phoneValid => SaudiMobile.isValid(phone);

  ContactForm copyWith({
    String? relation,
    String? relationOther,
    String? name,
    String? phone,
    bool? showErrors,
    bool? saving,
    String? errorKey,
    bool clearError = false,
  }) {
    return ContactForm(
      contactId: contactId,
      relation: relation ?? this.relation,
      relationOther: relationOther ?? this.relationOther,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      showErrors: showErrors ?? this.showErrors,
      saving: saving ?? this.saving,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [
    contactId,
    relation,
    relationOther,
    name,
    phone,
    showErrors,
    saving,
    errorKey,
  ];
}
