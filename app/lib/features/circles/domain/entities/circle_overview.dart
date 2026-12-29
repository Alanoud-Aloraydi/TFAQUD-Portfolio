import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/circle_member.dart';
import 'package:equatable/equatable.dart';

export 'package:app/features/circles/domain/entities/circle_member.dart';
export 'package:app/features/circles/domain/entities/edit_access.dart';

class CircleOverview extends Equatable {
  CircleOverview({
    required this.name,
    required this.patientName,
    required this.patientIsYou,
    required this.patientUsesApp,
    this.patientAvatarCode,
    this.appMode,
    required this.patientBirthDate,
    required this.city,
    required this.canManage,
    this.canManageMembers = false,
    this.canHandOver = false,
    bool? canLeave,
    required List<CircleMember> members,
    required List<CirclePendingInvitation> pendingInvitations,
  }) : canLeave = canLeave ?? canManage,
       members = List.unmodifiable(members),
       pendingInvitations = List.unmodifiable(pendingInvitations);

  final String name;
  final String patientName;
  final bool patientIsYou;
  final bool patientUsesApp;
  final String? patientAvatarCode;

  final CircleAppMode? appMode;
  final DateTime patientBirthDate;
  final String city;
  final bool canManage;

  final bool canManageMembers;

  final bool canHandOver;

  final bool canLeave;
  final List<CircleMember> members;
  final List<CirclePendingInvitation> pendingInvitations;

  bool get canEditPatientPhoto =>
      patientIsYou || (canManage && !patientUsesApp);

  bool get leaveDeletesCircle =>
      patientIsYou ||
      members.where((CircleMember member) => member.holdsMembership).length <=
          1;

  @override
  List<Object?> get props => [
    name,
    patientName,
    patientIsYou,
    patientUsesApp,
    patientAvatarCode,
    appMode,
    patientBirthDate,
    city,
    canManage,
    canManageMembers,
    canHandOver,
    canLeave,
    members,
    pendingInvitations,
  ];
}
