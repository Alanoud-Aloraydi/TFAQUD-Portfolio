import 'package:equatable/equatable.dart';

/// Names a photo so no widget knows the address it is read from
sealed class PhotoRef extends Equatable {
  const PhotoRef();

  // No account means the patient of the circle
  factory PhotoRef.person(String circleId, String? accountId) =>
      accountId == null
      ? PatientPhoto(circleId)
      : MemberPhoto(circleId, accountId);

  @override
  List<Object?> get props => const <Object?>[];
}

class AccountPhoto extends PhotoRef {
  const AccountPhoto();
}

class PatientPhoto extends PhotoRef {
  const PatientPhoto(this.circleId);

  final String circleId;

  @override
  List<Object?> get props => <Object?>[circleId];
}

class MemberPhoto extends PhotoRef {
  const MemberPhoto(this.circleId, this.accountId);

  final String circleId;
  final String accountId;

  @override
  List<Object?> get props => <Object?>[circleId, accountId];
}

class MedicationPhoto extends PhotoRef {
  const MedicationPhoto(this.circleId, this.planId);

  final String circleId;
  final String planId;

  @override
  List<Object?> get props => <Object?>[circleId, planId];
}
