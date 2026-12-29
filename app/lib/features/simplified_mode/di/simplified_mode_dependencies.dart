import 'package:app/features/snoozes/domain/usecases/task_snoozer.dart';
import 'package:app/features/prayer_times/domain/usecases/prayer_times_use_case.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/simplified_mode/domain/usecases/load_simplified_day.dart';
import 'package:app/features/simplified_mode/domain/usecases/simplified_mode_use_case.dart';
import 'package:app/features/simplified_mode/domain/usecases/simplified_settings.dart';
import 'package:app/features/simplified_mode/data/datasources/simplified_preferences.dart';
import 'package:app/features/simplified_mode/domain/repositories/simplified_settings_store.dart';
import 'package:get_it/get_it.dart';

void registerSimplifiedModeDependencies(GetIt getIt) {
  getIt.registerLazySingleton<SimplifiedSettingsStore>(
    SimplifiedPreferences.new,
  );
  getIt.registerLazySingleton<SimplifiedSettings>(
    () => SimplifiedSettings(getIt<SimplifiedSettingsStore>()),
  );
  getIt.registerLazySingleton<SimplifiedModeUseCase>(
    () => SimplifiedModeUseCase(
      LoadSimplifiedDay(
        getIt<MyCirclesUseCase>(),
        getIt<MedicationsUseCase>(),
        getIt<MeasurementsUseCase>(),
        getIt<AppointmentsUseCase>(),
        getIt<CirclesUseCase>(),
        getIt<PrayerTimesUseCase>(),
      ),
      getIt<MedicationsUseCase>(),
      getIt<MeasurementsUseCase>(),
      getIt<AppointmentsUseCase>(),
      getIt<TaskSnoozer>(),
    ),
  );
}
