import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';

import 'dart:typed_data';

import 'package:app/features/appointments/domain/entities/visit_paper.dart';

abstract class VisitsRepository {
  Future<Result<VisitPaper?, Failure>> get(String circleId, String id);

  Future<Result<VisitPaper, Failure>> save(
    String circleId,
    String id,
    VisitPaperDraft draft,
  );

  Future<Result<Uint8List, Failure>> audio(String circleId, String id);

  Future<Result<VisitPaper, Failure>> saveAudio(
    String circleId,
    String id,
    Uint8List bytes,
  );

  Future<Result<VisitPaper, Failure>> removeAudio(String circleId, String id);
}
