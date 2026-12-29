import 'package:app/features/weather/domain/entities/patient_weather.dart';
import 'package:app/features/weather/domain/repositories/weather_source.dart';

class ReadWeather {
  const ReadWeather(this._source);

  final WeatherSource _source;

  // No answer without the place of the patient's city
  Future<PatientWeather?> call(double? latitude, double? longitude) async =>
      latitude == null || longitude == null
      ? null
      : _source.now(latitude, longitude);
}
