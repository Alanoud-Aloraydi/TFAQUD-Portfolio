import 'package:app/features/home/domain/usecases/export_record.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:equatable/equatable.dart';

enum RecordExportStatus { loading, ready, failure }

class RecordExportState extends Equatable {
  const RecordExportState({
    this.status = RecordExportStatus.loading,
    this.plans,
    this.medicalFile,
    this.errorKey,
    this.busy = false,
  });

  final RecordExportStatus status;
  final RecordPlans? plans;
  final MedicalFile? medicalFile;
  final String? errorKey;

  final bool busy;

  RecordExportState copyWith({
    String? errorKey,
    bool clearError = false,
    bool? busy,
  }) => RecordExportState(
    status: status,
    plans: plans,
    medicalFile: medicalFile,
    errorKey: clearError ? null : (errorKey ?? this.errorKey),
    busy: busy ?? this.busy,
  );

  @override
  List<Object?> get props => [status, plans, medicalFile, errorKey, busy];
}
