import 'package:app/core/constants/circle_app_mode.dart';
import 'package:equatable/equatable.dart';

class NewCircleRequest extends Equatable {
  const NewCircleRequest({
    required this.addressee,
    required this.proposedAppMode,
  });

  /// The email or the username the request goes to
  final String addressee;

  final CircleAppMode proposedAppMode;

  @override
  List<Object?> get props => [addressee, proposedAppMode];
}

enum CircleRequestStatus { pending, accepted, declined, other }

class SentCircleRequest extends Equatable {
  const SentCircleRequest({
    required this.id,
    required this.addressee,
    required this.proposedAppMode,
    required this.status,
    this.createdAt,
    this.respondedAt,
  });

  final String id;
  final String addressee;
  final CircleAppMode proposedAppMode;
  final CircleRequestStatus status;

  final DateTime? respondedAt;

  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    addressee,
    proposedAppMode,
    status,
    createdAt,
    respondedAt,
  ];
}

class NewPatientCircle extends Equatable {
  const NewPatientCircle({
    required this.patientFirstName,
    required this.patientLastName,
    required this.birthDate,
    required this.city,
  });

  final String patientFirstName;
  final String patientLastName;
  final DateTime birthDate;
  final String city;

  @override
  List<Object?> get props => [
    patientFirstName,
    patientLastName,
    birthDate,
    city,
  ];
}
