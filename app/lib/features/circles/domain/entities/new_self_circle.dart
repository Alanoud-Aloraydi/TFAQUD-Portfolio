import 'package:equatable/equatable.dart';

class NewSelfCircle extends Equatable {
  const NewSelfCircle({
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
