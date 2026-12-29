import 'package:app/features/weather/domain/entities/patient_weather.dart';

class PatientWeatherModel {
  const PatientWeatherModel._();

  static PatientWeather? fromMap(Map<String, dynamic>? value) {
    if (value == null) return null;
    final Object? temperature = value['temperature'];
    final Object? condition = value['condition'];
    final Object? light = value['mark_light'];
    final Object? dark = value['mark_dark'];
    final Object? legal = value['legal_page'];
    if (temperature is! num ||
        condition is! String ||
        light is! String ||
        dark is! String ||
        legal is! String) {
      return null;
    }
    return PatientWeather(
      temperature: temperature.toDouble(),
      condition: condition,
      isDaylight: value['is_daylight'] != false,
      markLight: light,
      markDark: dark,
      legalPage: legal,
    );
  }
}
