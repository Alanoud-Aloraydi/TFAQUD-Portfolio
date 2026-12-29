import 'package:app/core/storage/key_value_store.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/reminders/data/datasources/plugin_phone_notifications.dart';
import 'package:app/features/reminders/data/localized_reminder_texts.dart';
import 'package:app/features/reminders/data/repositories/snooze_store_impl.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/snoozes/domain/repositories/snooze_sharing.dart';
import 'package:app/features/snoozes/domain/usecases/task_snoozer.dart';
import 'package:get_it/get_it.dart';

void registerRemindersDependencies(
  GetIt getIt, {
  required Stream<String> Function() pushTaps,
}) {
  getIt.registerLazySingleton<PhoneNotifications>(
    () => PluginPhoneNotifications(pushTaps: pushTaps()),
  );
  getIt.registerLazySingleton<DoseReminders>(
    () => DoseReminders(
      getIt<MedicationsUseCase>(),
      getIt<PhoneNotifications>(),
      texts: const LocalizedReminderTexts(),
      store: getIt<KeyValueStore>(),
      snoozeStore: SnoozeStoreImpl(getIt<KeyValueStore>()),
      measurements: getIt<MeasurementsUseCase>(),
      appointments: getIt<AppointmentsUseCase>(),
      sharing: getIt<SnoozeSharing>(),
    ),
  );
  getIt.registerLazySingleton<TaskSnoozer>(getIt.call<DoseReminders>);
}
