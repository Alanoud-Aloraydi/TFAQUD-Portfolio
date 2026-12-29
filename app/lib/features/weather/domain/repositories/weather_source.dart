import 'package:app/features/weather/domain/entities/patient_weather.dart';

abstract interface class WeatherSource {
  Future<PatientWeather?> now(double latitude, double longitude);
}
