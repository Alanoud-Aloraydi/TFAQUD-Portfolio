import 'package:app/features/circles/domain/entities/edit_access.dart';
import 'package:equatable/equatable.dart';

class CircleMember extends Equatable {
  const CircleMember({
    required this.name,
    required this.isYou,
    this.isPatient = false,
    this.accountId,
    this.avatarCode,
    this.isManager = true,
    bool? canEdit,
    this.isLeader = false,
    this.access,
    this.phoneNumber,
  }) : canEdit = canEdit ?? isManager;

  final String name;
  final bool isYou;

  final bool isPatient;
  final String? accountId;
  final String? avatarCode;
  final bool isManager;
  final bool canEdit;

  final bool isLeader;

  final EditAccess? access;

  EditAccess get editAccess => access ?? EditAccess.all(canEdit);

  final String? phoneNumber;

  bool get isViewOnly => !isManager && !isPatient;

  bool get holdsMembership => isManager || !isPatient;

  @override
  List<Object?> get props => [
    name,
    isYou,
    isPatient,
    accountId,
    avatarCode,
    isManager,
    canEdit,
    isLeader,
    access,
    phoneNumber,
  ];
}

class CirclePendingInvitation extends Equatable {
  const CirclePendingInvitation({
    required this.id,
    required this.addressee,
    required this.createdAt,
    this.lastSentAt,
  });

  final String id;
  final String addressee;
  final DateTime createdAt;

  final DateTime? lastSentAt;

  DateTime get sentAt => lastSentAt ?? createdAt;

  @override
  List<Object?> get props => [id, addressee, createdAt, lastSentAt];
}
