import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/features/account/domain/usecases/signed_in_phone.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/push/domain/usecases/push_registration.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/utils/device_zone.dart';
import 'package:app/features/account/data/datasources/profile_remote_data_source.dart';
import 'package:app/features/account/data/repositories/profile_repository_impl.dart';
import 'package:app/features/account/domain/repositories/profile_repository.dart';
import 'package:app/features/account/domain/usecases/delete_account.dart';
import 'package:app/features/account/domain/usecases/load_account.dart';
import 'package:app/features/account/domain/usecases/profile_use_case.dart';
import 'package:app/features/account/domain/usecases/save_account_profile.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:get_it/get_it.dart';

void registerAccountDependencies(GetIt getIt) {
  getIt.registerLazySingleton<BaseProfileRemoteDataSource>(
    () => ProfileRemoteDataSource(getIt<DioClient>()),
  );
  getIt.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(
      getIt<BaseProfileRemoteDataSource>(),
      getIt<DeviceZone>(),
    ),
  );
  getIt.registerLazySingleton<ProfileUseCase>(
    () => ProfileUseCase(getIt<ProfileRepository>()),
  );
  getIt.registerLazySingleton<LoadAccount>(
    () => LoadAccount(
      getIt<CirclesUseCase>(),
      getIt<CircleRequestsUseCase>(),
      getIt<MyCirclesUseCase>(),
    ),
  );
  getIt.registerLazySingleton<SaveAccountProfile>(
    () =>
        SaveAccountProfile(getIt<ProfileUseCase>(), getIt<MyCirclesUseCase>()),
  );
  getIt.registerLazySingleton<DeleteAccount>(
    () => DeleteAccount(getIt<CirclesUseCase>(), getIt<AuthUseCase>()),
  );
  getIt.registerFactory<SignedInPhone>(
    () => SignedInPhone(
      getIt<MyCirclesUseCase>(),
      getIt<DoseReminders>(),
      getIt<CalendarSync>(),
      getIt<PushRegistration>(),
      getIt<PhotoRepository>(),
    ),
  );
}
