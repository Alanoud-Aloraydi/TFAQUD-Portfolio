import 'package:equatable/equatable.dart';

class CompleteCircleRequest extends Equatable {
  const CompleteCircleRequest({
    required this.name,
    required this.birthDate,
    required this.city,
  });

  final String name;
  final DateTime birthDate;
  final String city;

  @override
  List<Object?> get props => [name, birthDate, city];
}
