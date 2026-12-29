import 'package:app/features/weather/domain/usecases/read_weather.dart';
import 'package:app/features/weather/data/datasources/apple_weather.dart';
import 'package:app/features/weather/domain/repositories/weather_source.dart';
import 'package:get_it/get_it.dart';

void registerWeatherDependencies(GetIt getIt) {
  getIt.registerLazySingleton<WeatherSource>(AppleWeather.new);
  getIt.registerLazySingleton<ReadWeather>(
    () => ReadWeather(getIt<WeatherSource>()),
  );
}
