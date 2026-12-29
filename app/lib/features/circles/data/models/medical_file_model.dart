import 'package:app/core/utils/api_date.dart';
import 'package:app/core/utils/time_zones.dart';
import 'package:app/features/circles/domain/entities/emergency_card.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';

class MedicalFileModel {
  const MedicalFileModel(this._entity);

  final MedicalFile _entity;

  factory MedicalFileModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> patient =
        json['patient'] as Map<String, dynamic>;
    return MedicalFileModel(
      MedicalFile(
        patient: PatientBasics(
          firstName: patient['first_name'] as String? ?? '',
          lastName: patient['last_name'] as String? ?? '',
          birthDate: parseDate(patient['birth_date'] as String),
          city: patient['city'] as String? ?? '',
          hasAccount: patient['has_account'] as bool? ?? false,
          timeZone: patient['time_zone'] as String? ?? defaultPatientZone,
        ),
        profile: MedicalProfileJson.fromJson(
          json['medical_profile'] as Map<String, dynamic>,
        ),
        contacts: emergencyContactsOf(json['emergency_contacts']),
      ),
    );
  }

  MedicalFile toEntity() => _entity;

  static DateTime parseDate(String iso) {
    final List<String> parts = iso.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }
}

class MedicalProfileAnswerModel {
  const MedicalProfileAnswerModel(this._profile);

  final MedicalProfileDraft _profile;

  factory MedicalProfileAnswerModel.fromJson(Map<String, dynamic> json) {
    return MedicalProfileAnswerModel(
      MedicalProfileJson.fromJson(
        json['medical_profile'] as Map<String, dynamic>,
      ),
    );
  }

  MedicalProfileDraft toEntity() => _profile;
}

class PatientUpdateModel {
  const PatientUpdateModel(this._update);

  final PatientUpdate _update;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'birth_date': apiDate(_update.birthDate),
      'city': _update.city,
      'first_name': ?_update.firstName,
      'last_name': ?_update.lastName,
      'time_zone': ?_update.timeZone,
    };
  }
}

class EmergencyContactModel {
  const EmergencyContactModel(this._entity);

  final EmergencyContact _entity;

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) {
    return EmergencyContactModel(
      EmergencyContact(
        id: json['id'] as String,
        name: json['name'] as String,
        relation: json['relation'] as String,
        relationOther: json['relation_other'] as String?,
        phoneNumber: json['phone_number'] as String,
        verified: json['verified'] as bool? ?? false,
        accountId:
            (json['account'] as Map<String, dynamic>?)?['account_id']
                as String?,
        avatarCode:
            (json['account'] as Map<String, dynamic>?)?['avatar_code']
                as String?,
      ),
    );
  }

  factory EmergencyContactModel.fromAnswer(Map<String, dynamic> json) {
    return EmergencyContactModel.fromJson(
      json['emergency_contact'] as Map<String, dynamic>,
    );
  }

  EmergencyContact toEntity() => _entity;

  static Map<String, dynamic> draftToJson(ContactDraft draft) {
    return <String, dynamic>{
      'name': draft.name,
      'relation': draft.relation,
      // The server refuses the words without «أخرى»
      if (draft.relationOther != null) 'relation_other': draft.relationOther,
      'phone_number': draft.phoneNumber,
    };
  }
}

class EmergencyCardModel {
  const EmergencyCardModel(this._entity);

  final EmergencyCard _entity;

  factory EmergencyCardModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> card =
        json['emergency_card'] as Map<String, dynamic>;
    return EmergencyCardModel(
      EmergencyCard(
        firstName: card['first_name'] as String? ?? '',
        lastName: card['last_name'] as String? ?? '',
        profile: MedicalProfileJson.fromJson(card),
        contacts: emergencyContactsOf(card['emergency_contacts']),
      ),
    );
  }

  EmergencyCard toEntity() => _entity;
}

List<EmergencyContact> emergencyContactsOf(Object? value) {
  return <EmergencyContact>[
    for (final Object? item in (value as List<dynamic>? ?? <dynamic>[]))
      EmergencyContactModel.fromJson(item as Map<String, dynamic>).toEntity(),
  ];
}

abstract class MedicalProfileJson {
  MedicalProfileJson._();

  static MedicalProfileDraft fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic>? conditions =
        json['conditions'] as Map<String, dynamic>?;
    final Map<String, dynamic>? allergies =
        json['allergies'] as Map<String, dynamic>?;
    return MedicalProfileDraft(
      bloodType: json['blood_type'] as String?,
      conditions: conditions == null ? null : _conditions(conditions),
      allergies: allergies == null ? null : _allergies(allergies),
    );
  }

  static ConditionsDraft? _conditions(Map<String, dynamic> json) {
    switch (json['status']) {
      case 'none':
        return const ConditionsDraft.none();
      case 'listed':
        return ConditionsDraft.listed(
          codes: _strings(json['codes']),
          other: json['other'] as String?,
        );
      default:
        return null;
    }
  }

  static AllergiesDraft? _allergies(Map<String, dynamic> json) {
    switch (json['status']) {
      case 'none':
        return const AllergiesDraft.none();
      case 'listed':
        return AllergiesDraft.listed(
          medication: _strings(json['medication']),
          otherMedication: json['other_medication'] as String?,
          food: _strings(json['food']),
          otherFood: json['other_food'] as String?,
        );
      default:
        return null;
    }
  }

  static List<String> _strings(Object? value) {
    return <String>[
      for (final Object? item in (value as List<dynamic>? ?? <dynamic>[]))
        item as String,
    ];
  }

  static Map<String, dynamic> toPatchJson(MedicalProfileDraft profile) {
    final ConditionsDraft? conditions = profile.conditions;
    final AllergiesDraft? allergies = profile.allergies;
    return <String, dynamic>{
      'blood_type': profile.bloodType,
      'conditions': conditions == null
          ? null
          : <String, dynamic>{
              'status': conditions.answer.name,
              'codes': conditions.codes,
              'other': conditions.other,
            },
      'allergies': allergies == null
          ? null
          : <String, dynamic>{
              'status': allergies.answer.name,
              'medication': allergies.medication,
              'other_medication': allergies.otherMedication,
              'food': allergies.food,
              'other_food': allergies.otherFood,
            },
    };
  }
}
