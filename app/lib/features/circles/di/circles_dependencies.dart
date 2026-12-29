import 'package:app/features/circles/data/datasources/medical_file_remote_data_source.dart';
import 'package:app/features/circles/data/repositories/emergency_card_pdf_exporter.dart';
import 'package:app/features/circles/data/repositories/medical_file_repository_impl.dart';
import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/features/circles/domain/usecases/share_emergency_card.dart';
import 'package:app/features/circles/data/datasources/circle_requests_remote_data_source.dart';
import 'package:app/features/circles/data/repositories/circle_requests_repository_impl.dart';
import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:get_storage/get_storage.dart';
import 'package:app/features/circles/data/datasources/my_circles_local_data_source.dart';
import 'package:app/features/circles/data/datasources/my_circles_remote_data_source.dart';
import 'package:app/features/circles/data/repositories/my_circles_repository_impl.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/utils/device_zone.dart';
import 'package:app/features/circles/data/datasources/circles_remote_data_source.dart';
import 'package:app/features/circles/data/repositories/circles_repository_impl.dart';
import 'package:app/features/circles/domain/repositories/circles_repository.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/emergency_contacts.dart';
import 'package:app/features/circles/domain/usecases/manage_circle_members.dart';
import 'package:get_it/get_it.dart';

void registerCirclesDependencies(GetIt getIt) {
  getIt.registerLazySingleton<BaseCirclesRemoteDataSource>(
    () => CirclesRemoteDataSource(getIt<DioClient>()),
  );
  getIt.registerLazySingleton<CirclesRepository>(
    () => CirclesRepositoryImpl(
      getIt<BaseCirclesRemoteDataSource>(),
      getIt<DeviceZone>(),
    ),
  );
  getIt.registerLazySingleton<CircleRequestsUseCase>(
    () => CircleRequestsUseCase(
      CircleRequestsRepositoryImpl(
        CircleRequestsRemoteDataSource(getIt<DioClient>()),
        getIt<DeviceZone>(),
      ),
    ),
  );
  getIt.registerLazySingleton<MedicalFileUseCase>(
    () => MedicalFileUseCase(
      MedicalFileRepositoryImpl(
        MedicalFileRemoteDataSource(getIt<DioClient>()),
      ),
    ),
  );
  getIt.registerLazySingleton<MyCirclesUseCase>(
    () => MyCirclesUseCase(
      MyCirclesRepositoryImpl(
        MyCirclesRemoteDataSource(getIt<DioClient>()),
        MyCirclesLocalDataSource(getIt<GetStorage>()),
      ),
    ),
  );
  getIt.registerLazySingleton<CirclesUseCase>(
    () => CirclesUseCase(getIt<CirclesRepository>()),
  );
  getIt.registerLazySingleton<ShareEmergencyCard>(
    () => const ShareEmergencyCard(EmergencyCardPdfExporter()),
  );
  getIt.registerLazySingleton<EmergencyContacts>(
    () => EmergencyContacts(getIt<MedicalFileUseCase>()),
  );
  getIt.registerLazySingleton<ManageCircleMembers>(
    () => ManageCircleMembers(getIt<CirclesUseCase>()),
  );
}
