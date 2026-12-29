import 'package:equatable/equatable.dart';

/// What the person saves on their profile where null leaves a field as it is
class ProfileChanges extends Equatable {
  const ProfileChanges({
    required this.firstName,
    required this.lastName,
    required this.displayName,
    this.birthDate,
    this.city,
    this.username,
    this.phoneNumber,
  });

  final String firstName;
  final String lastName;
  final String displayName;
  final DateTime? birthDate;
  final String? city;
  final String? username;

  /// An empty text removes the number
  final String? phoneNumber;

  @override
  List<Object?> get props => <Object?>[
    firstName,
    lastName,
    displayName,
    birthDate,
    city,
    username,
    phoneNumber,
  ];
}
