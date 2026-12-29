import 'package:equatable/equatable.dart';

class PatientWeather extends Equatable {
  const PatientWeather({
    required this.temperature,
    required this.condition,
    required this.isDaylight,
    required this.markLight,
    required this.markDark,
    required this.legalPage,
  });

  final double temperature;

  final String condition;
  final bool isDaylight;

  final String markLight;
  final String markDark;

  final String legalPage;

  int get degrees => temperature.round();

  @override
  List<Object?> get props => [
    temperature,
    condition,
    isDaylight,
    markLight,
    markDark,
    legalPage,
  ];
}
