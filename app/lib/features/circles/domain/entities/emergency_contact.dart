import 'package:app/core/utils/saudi_mobile.dart';
import 'package:equatable/equatable.dart';

class EmergencyContact extends Equatable {
  const EmergencyContact({
    required this.id,
    required this.name,
    required this.relation,
    required this.phoneNumber,
    this.relationOther,
    this.verified = false,
    this.accountId,
    this.avatarCode,
  });

  final String id;
  final String name;

  final String relation;

  final String? relationOther;

  final String phoneNumber;

  final bool verified;

  final String? accountId;
  final String? avatarCode;

  String get initial {
    final String trimmed = name.trim();
    return trimmed.isEmpty ? '' : String.fromCharCode(trimmed.runes.first);
  }

  String get nationalNumber => SaudiMobile.national(phoneNumber);

  @override
  List<Object?> get props => [
    id,
    name,
    relation,
    relationOther,
    phoneNumber,
    verified,
    accountId,
    avatarCode,
  ];
}

class ContactDraft extends Equatable {
  const ContactDraft({
    required this.name,
    required this.relation,
    required this.phoneNumber,
    this.relationOther,
  });

  final String name;
  final String relation;

  final String? relationOther;

  final String phoneNumber;

  @override
  List<Object?> get props => [name, relation, relationOther, phoneNumber];
}

abstract final class EmergencyNumber {
  static const String ambulance = '997';
}
