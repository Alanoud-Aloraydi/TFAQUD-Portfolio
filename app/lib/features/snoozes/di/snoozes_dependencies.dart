import 'package:app/core/network/dio_client.dart';
import 'package:app/features/snoozes/data/repositories/snooze_sharing_impl.dart';
import 'package:app/features/snoozes/domain/repositories/snooze_sharing.dart';
import 'package:get_it/get_it.dart';

void registerSnoozesDependencies(GetIt getIt) {
  getIt.registerLazySingleton<SnoozeSharing>(
    () => SnoozeSharingImpl(getIt<DioClient>()),
  );
}
