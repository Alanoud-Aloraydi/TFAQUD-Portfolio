import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/home/domain/entities/export_period.dart';
import 'package:app/features/home/domain/entities/record_export_data.dart';
import 'package:app/features/home/domain/entities/record_pdf_model.dart';
import 'package:app/features/home/domain/usecases/export_record.dart';
import 'package:app/features/home/presentation/cubit/record_export_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RecordExportCubit extends Cubit<RecordExportState> {
  RecordExportCubit(this._medicalFiles, this._export, this._circleId)
    : super(const RecordExportState());

  final MedicalFileUseCase _medicalFiles;
  final ExportRecord _export;
  final String _circleId;

  Future<void> load() async {
    final (plans, file) = await (
      _export.plans(_circleId),
      _medicalFiles.getMedicalFile(_circleId),
    ).wait;
    if (isClosed) return;
    emit(
      RecordExportState(
        // Only the patient's page is lost without the medical file
        status: plans.isSuccess()
            ? RecordExportStatus.ready
            : RecordExportStatus.failure,
        plans: plans.tryGetSuccess(),
        medicalFile: file.tryGetSuccess(),
        errorKey: (plans.tryGetError() ?? file.tryGetError())?.messageKey,
      ),
    );
  }

  Future<RecordExportData?> collect({
    required RecordExportOptions options,
    required ExportPeriod period,
    required PatientClock clock,
  }) async {
    emit(state.copyWith(busy: true, clearError: true));
    final result = await _export.collect(
      circleId: _circleId,
      options: options,
      period: period,
      clock: clock,
      plans: state.plans!.medications,
      medicalFile: state.medicalFile,
    );
    _settle(result);
    return result.tryGetSuccess();
  }

  void _settle(Result<Object?, Failure> result) {
    if (isClosed) return;
    emit(
      state.copyWith(busy: false, errorKey: result.tryGetError()?.messageKey),
    );
  }

  Future<bool> share({
    required RecordPdfDocument document,
    required String Function(int page, int pages) pageLabel,
    required String filename,
  }) async {
    if (state.busy || document.sections.isEmpty) {
      emit(state.copyWith(errorKey: 'record_export.select_one'));
      return false;
    }
    emit(state.copyWith(busy: true, clearError: true));
    final result = await _export.share(
      document: document,
      pageLabel: pageLabel,
      filename: filename,
    );
    _settle(result);
    return result.isSuccess();
  }
}
