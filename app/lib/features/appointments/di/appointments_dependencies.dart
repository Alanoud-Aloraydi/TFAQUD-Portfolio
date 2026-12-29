import 'package:app/features/appointments/domain/usecases/visit_voice_note.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/private_files.dart';
import 'package:app/features/appointments/data/datasources/appointment_remote_data_source.dart';
import 'package:app/features/appointments/data/datasources/visit_audio_service.dart';
import 'package:app/features/appointments/data/datasources/visit_remote_data_source.dart';
import 'package:app/features/appointments/data/repositories/appointments_repository_impl.dart';
import 'package:app/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:app/features/appointments/domain/repositories/visits_repository.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/appointments/domain/usecases/visits_use_case.dart';
import 'package:get_it/get_it.dart';

void registerAppointmentsDependencies(GetIt getIt) {
  getIt.registerLazySingleton<AppointmentsRepository>(
    () => AppointmentsRepositoryImpl(
      AppointmentRemoteDataSource(getIt<DioClient>()),
    ),
  );
  getIt.registerLazySingleton<AppointmentsUseCase>(
    () => AppointmentsUseCase(getIt<AppointmentsRepository>()),
  );
  getIt.registerLazySingleton<VisitsRepository>(
    () => VisitsRepositoryImpl(
      VisitRemoteDataSource(getIt<DioClient>(), getIt<PrivateFiles>()),
    ),
  );
  getIt.registerLazySingleton<VisitsUseCase>(
    () => VisitsUseCase(getIt<VisitsRepository>()),
  );
  // One per visit page since a recorder shared and disposed with the first page left later pages unable to record
  getIt.registerFactory<VisitVoiceNote>(
    () => VisitVoiceNote(getIt<VisitsRepository>(), VisitAudioService()),
  );
}
