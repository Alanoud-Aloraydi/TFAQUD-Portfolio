import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';

import 'dart:typed_data';

import 'package:app/features/appointments/domain/entities/visit_paper.dart';
import 'package:app/features/appointments/domain/repositories/visits_repository.dart';

class VisitsUseCase {
  VisitsUseCase(this._repository);

  final VisitsRepository _repository;

  Future<Result<VisitPaper?, Failure>> get(String circleId, String id) =>
      _repository.get(circleId, id);

  Future<Result<VisitPaper, Failure>> save(
    String circleId,
    String id,
    VisitPaperDraft draft,
  ) => _repository.save(circleId, id, draft);

  Future<Result<Uint8List, Failure>> audio(String circleId, String id) =>
      _repository.audio(circleId, id);

  Future<Result<VisitPaper, Failure>> saveAudio(
    String circleId,
    String id,
    Uint8List bytes,
  ) => _repository.saveAudio(circleId, id, bytes);

  Future<Result<VisitPaper, Failure>> removeAudio(String circleId, String id) =>
      _repository.removeAudio(circleId, id);
}
