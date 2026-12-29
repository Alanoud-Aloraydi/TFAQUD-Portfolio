import 'dart:typed_data';

import 'package:app/core/errors/failure.dart';
import 'package:app/features/appointments/domain/entities/visit_paper.dart';
import 'package:app/features/appointments/domain/repositories/visit_audio.dart';
import 'package:app/features/appointments/domain/repositories/visits_repository.dart';
import 'package:multiple_result/multiple_result.dart';

// The voice note of one visit from the microphone to the server and back
class VisitVoiceNote {
  const VisitVoiceNote(this._visits, this._audio);

  final VisitsRepository _visits;
  final VisitAudio _audio;

  Future<Result<void, Failure>> start() => _audio.start();

  Future<Result<VisitPaper, Failure>> stopAndSave(
    String circleId,
    String visitId,
  ) async => switch (await _audio.stop()) {
    Success(success: final Uint8List bytes) => await _visits.saveAudio(
      circleId,
      visitId,
      bytes,
    ),
    Error(:final Failure error) => Error(error),
  };

  Future<void> cancel() => _audio.cancel();

  // Answers with how long the note is
  Future<Result<Duration?, Failure>> prepare(
    String circleId,
    String visitId,
  ) async => switch (await _visits.audio(circleId, visitId)) {
    Success(success: final Uint8List bytes) => await _audio.prepare(bytes),
    Error(:final Failure error) => Error(error),
  };

  Future<Result<void, Failure>> play() => _audio.play();

  Future<void> stopPlayback() => _audio.stopPlayback();

  Future<Result<VisitPaper, Failure>> remove(
    String circleId,
    String visitId,
  ) async => switch (await _audio.stopPlayback()) {
    Success() => await _visits.removeAudio(circleId, visitId),
    Error(:final Failure error) => Error(error),
  };

  Future<void> dispose() => _audio.dispose();
}
