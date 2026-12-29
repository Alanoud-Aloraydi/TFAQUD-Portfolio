import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/appointments/domain/usecases/visits_use_case.dart';
import 'package:app/features/home/data/datasources/dose_retention_memory.dart';
import 'package:app/features/home/data/datasources/record_pdf_exporter.dart';
import 'package:app/features/home/domain/repositories/dose_retention_store.dart';
import 'package:app/features/home/domain/repositories/record_exporter.dart';
import 'package:app/features/home/domain/usecases/export_record.dart';
import 'package:app/features/home/domain/usecases/settle_dose_retention.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:get_it/get_it.dart';

void registerHomeDependencies(GetIt getIt) {
  getIt.registerLazySingleton<RecordExporter>(RecordPdfExporter.new);
  getIt.registerLazySingleton<ExportRecord>(
    () => ExportRecord(
      getIt<MedicationsUseCase>(),
      getIt<MeasurementsUseCase>(),
      getIt<AppointmentsUseCase>(),
      getIt<VisitsUseCase>(),
      getIt<RecordExporter>(),
    ),
  );
  getIt.registerLazySingleton<DoseRetentionStore>(DoseRetentionMemory.new);
  getIt.registerLazySingleton<SettleDoseRetention>(
    () => SettleDoseRetention(getIt<DoseRetentionStore>()),
  );
}
