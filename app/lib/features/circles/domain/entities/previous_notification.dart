import 'package:equatable/equatable.dart';

enum PreviousKind {
  invitationReceived,

  invitationSent,

  requestReceived,

  requestSent,
}

class PreviousNotification extends Equatable {
  const PreviousNotification({
    required this.id,
    required this.kind,
    required this.accepted,
    this.superseded = false,
    required this.answeredAt,
    this.circleName,
    this.otherName,
    this.otherAvatarCode,
    this.otherAddressee,
  });

  final String id;
  final PreviousKind kind;

  final bool accepted;

  final bool superseded;

  String get outcome => superseded
      ? 'superseded'
      : accepted
      ? 'accepted'
      : 'declined';
  final DateTime answeredAt;

  final String? circleName;

  final String? otherName;

  final String? otherAvatarCode;

  final String? otherAddressee;

  @override
  List<Object?> get props => [
    id,
    kind,
    accepted,
    superseded,
    answeredAt,
    circleName,
    otherName,
    otherAvatarCode,
    otherAddressee,
  ];
}
