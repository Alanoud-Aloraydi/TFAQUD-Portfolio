import 'package:app/features/calendar_sync/domain/usecases/calendar_choices.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/calendar_sync/data/repositories/device_calendar_sync.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/snoozes/domain/usecases/task_snoozer.dart';
import 'package:get_it/get_it.dart';

void registerCalendarSyncDependencies(GetIt getIt) {
  getIt.registerLazySingleton<CalendarSync>(
    () => DeviceCalendarSync(
      getIt<MedicationsUseCase>(),
      getIt<MeasurementsUseCase>(),
      getIt<AppointmentsUseCase>(),
      snoozes: getIt<TaskSnoozer>().snoozes,
    ),
  );
  getIt.registerLazySingleton<CalendarChoices>(
    () => CalendarChoices(getIt<CalendarSync>()),
  );
}
