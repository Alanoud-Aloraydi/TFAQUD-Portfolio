import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:equatable/equatable.dart';

class ReceivedCircleRequest extends Equatable {
  const ReceivedCircleRequest({
    required this.id,
    required this.status,
    required this.circleName,
    required this.proposedAppMode,
    required this.requesterName,
    this.requesterAvatarCode,
    this.createdAt,
  });

  final String id;

  final CircleRequestStatus status;

  final String circleName;
  final CircleAppMode proposedAppMode;

  final String requesterName;

  final String? requesterAvatarCode;
  final DateTime? createdAt;

  bool get isAccepted => status == CircleRequestStatus.accepted;

  @override
  List<Object?> get props => [
    id,
    status,
    circleName,
    proposedAppMode,
    requesterName,
    requesterAvatarCode,
    createdAt,
  ];
}

class ReceivedInvitation extends Equatable {
  const ReceivedInvitation({
    required this.id,
    required this.circleName,
    this.invitedByName,
    this.invitedByAvatarCode,
    this.createdAt,
  });

  final String id;
  final String circleName;

  final String? invitedByName;

  final String? invitedByAvatarCode;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    circleName,
    invitedByName,
    invitedByAvatarCode,
    createdAt,
  ];
}
