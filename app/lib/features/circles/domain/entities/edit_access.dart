import 'package:equatable/equatable.dart';

enum CareArea { medications, measurements, appointments }

class EditAccess extends Equatable {
  const EditAccess({
    required this.medications,
    required this.measurements,
    required this.appointments,
  });

  const EditAccess.all(bool allowed)
    : medications = allowed,
      measurements = allowed,
      appointments = allowed;

  final bool medications;
  final bool measurements;
  final bool appointments;

  bool of(CareArea area) => switch (area) {
    CareArea.medications => medications,
    CareArea.measurements => measurements,
    CareArea.appointments => appointments,
  };

  bool get any => medications || measurements || appointments;

  @override
  List<Object?> get props => [medications, measurements, appointments];
}
