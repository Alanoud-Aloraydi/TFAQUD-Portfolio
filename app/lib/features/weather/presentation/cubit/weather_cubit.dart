import 'package:app/features/weather/domain/entities/patient_weather.dart';
import 'package:app/features/weather/domain/usecases/read_weather.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WeatherCubit extends Cubit<PatientWeather?> {
  WeatherCubit(this._readWeather) : super(null);

  final ReadWeather _readWeather;
  int _asked = 0;

  Future<void> read(double? latitude, double? longitude) async {
    final int ask = ++_asked;
    final PatientWeather? weather = await _readWeather(latitude, longitude);
    if (!isClosed && ask == _asked) emit(weather);
  }
}
