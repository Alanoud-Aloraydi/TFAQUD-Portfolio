import 'package:app/features/weather/data/models/patient_weather_model.dart';
import 'package:app/features/weather/domain/entities/patient_weather.dart';
import 'package:app/features/weather/domain/repositories/weather_source.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppleWeather implements WeatherSource {
  AppleWeather({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const MethodChannel channel = MethodChannel('tafaqod/weather');

  static const Duration maxAge = Duration(minutes: 30);

  final DateTime Function() _clock;
  final Map<String, (DateTime, PatientWeather?)> _read =
      <String, (DateTime, PatientWeather?)>{};

  @override
  Future<PatientWeather?> now(double latitude, double longitude) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return null;
    // About a kilometre counts as the same city
    final String place =
        '${latitude.toStringAsFixed(2)},${longitude.toStringAsFixed(2)}';
    final DateTime now = _clock();
    if (_read[place] case (final DateTime at, final PatientWeather? cached)
        when now.difference(at) < maxAge) {
      return cached;
    }
    PatientWeather? weather;
    try {
      weather = PatientWeatherModel.fromMap(
        await channel.invokeMapMethod<String, dynamic>('current', {
          'latitude': latitude,
          'longitude': longitude,
        }),
      );
    } on PlatformException catch (error) {
      debugPrint('AppleWeather.now failed: $error');
    } on MissingPluginException catch (error) {
      debugPrint('AppleWeather.now failed: $error');
    }
    _read[place] = (now, weather);
    return weather;
  }
}
