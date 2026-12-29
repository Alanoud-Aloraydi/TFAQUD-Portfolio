import 'package:app/core/network/dio_client.dart';
import 'package:app/features/push/data/datasources/one_signal_remote_push.dart';
import 'package:app/features/push/data/repositories/push_subscriptions_impl.dart';
import 'package:app/features/push/domain/repositories/push_subscriptions.dart';
import 'package:app/features/push/domain/repositories/remote_push.dart';
import 'package:app/features/push/domain/usecases/push_registration.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:get_it/get_it.dart';

void registerPushDependencies(GetIt getIt) {
  getIt.registerLazySingleton<RemotePush>(OneSignalRemotePush.new);
  getIt.registerLazySingleton<PushSubscriptions>(
    () => PushSubscriptionsImpl(getIt<DioClient>()),
  );
  getIt.registerLazySingleton<PushRegistration>(
    () => PushRegistration(
      getIt<PhoneNotifications>(),
      remote: getIt<RemotePush>(),
      subscriptions: getIt<PushSubscriptions>(),
      onServerReminds: getIt<DoseReminders>().server.set,
    ),
  );
}
