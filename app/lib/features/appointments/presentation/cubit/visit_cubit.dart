import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/features/appointments/domain/usecases/visit_voice_note.dart';

import 'dart:async';

import 'package:app/features/appointments/domain/entities/visit_paper.dart';
import 'package:app/features/appointments/domain/usecases/visits_use_case.dart';
import 'package:app/features/appointments/presentation/cubit/visit_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class VisitCubit extends Cubit<VisitState> {
  VisitCubit(this._visits, this._voice, this.circleId, this.appointmentId)
    : super(const VisitState());

  final VisitsUseCase _visits;
  final VisitVoiceNote _voice;
  final String circleId;
  final String appointmentId;

  @override
  Future<void> close() async {
    _recordingTimer?.cancel();
    if (state.recording) await _voice.cancel();
    await _voice.dispose();
    await super.close();
  }

  Timer? _recordingTimer;

  Future<void> load() async {
    emit(state.copyWith(loading: true, loadFailed: false, clearError: true));
    final result = await _visits.get(circleId, appointmentId);
    if (isClosed) return;
    emit(
      result.when(
        (VisitPaper? paper) =>
            state.copyWith(loading: false, paper: paper, replacePaper: true),
        (Failure failure) => state.copyWith(
          loading: false,
          loadFailed: true,
          errorKey: failure.messageKey,
        ),
      ),
    );
  }

  Future<bool> save(VisitPaperDraft draft) async {
    if (state.saving) return false;
    emit(state.copyWith(saving: true, clearError: true));
    final result = await _visits.save(circleId, appointmentId, draft);
    _showSaved(result);
    return result.isSuccess();
  }

  void _showSaved(
    Result<VisitPaper, Failure> result, {
    int? audioSeconds,
    bool? playing,
  }) {
    if (isClosed) return;
    emit(
      result.when(
        (VisitPaper paper) => state.copyWith(
          saving: false,
          paper: paper,
          replacePaper: true,
          audioSeconds: audioSeconds,
          playing: playing,
        ),
        (Failure failure) =>
            state.copyWith(saving: false, errorKey: failure.messageKey),
      ),
    );
  }

  Future<void> stopAndSaveRecording() async {
    if (!state.recording) return;
    _recordingTimer?.cancel();
    emit(state.copyWith(recording: false, saving: true, clearError: true));
    _showSaved(
      await _voice.stopAndSave(circleId, appointmentId),
      audioSeconds: state.recordedSeconds,
    );
  }

  bool _starting = false;

  Future<void> startRecording() async {
    if (_starting || state.recording || state.saving) return;
    _starting = true;
    final Failure? failure = (await _voice.start()).tryGetError();
    _starting = false;
    // The screen can leave while the prompt is open and close has already disposed the recorder then
    if (isClosed) return;
    if (failure != null) {
      emit(state.copyWith(errorKey: failure.messageKey));
      return;
    }
    emit(state.copyWith(recording: true, recordedSeconds: 0, clearError: true));
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isClosed) return;
      final seconds = state.recordedSeconds + 1;
      emit(state.copyWith(recordedSeconds: seconds));
      if (seconds >= maxRecordingSeconds) unawaited(stopAndSaveRecording());
    });
  }

  Future<void> cancelRecording() async {
    if (!state.recording) return;
    _recordingTimer?.cancel();
    await _voice.cancel();
    if (!isClosed) emit(state.copyWith(recording: false));
  }

  bool _preparing = false;

  Future<void> playAudio() async {
    if (_preparing || state.playing || state.paper?.hasAudio != true) return;
    _preparing = true;
    final result = await _voice.prepare(circleId, appointmentId);
    if (!isClosed) await _playPrepared(result);
    _preparing = false;
  }

  Future<void> _playPrepared(Result<Duration?, Failure> prepared) async {
    if (prepared.tryGetError() case final Failure failure) {
      emit(state.copyWith(errorKey: failure.messageKey));
      return;
    }
    emit(
      state.copyWith(
        playing: true,
        audioSeconds: prepared.tryGetSuccess()?.inSeconds,
        clearError: true,
      ),
    );
    final Failure? failure = (await _voice.play()).tryGetError();
    if (isClosed) return;
    emit(state.copyWith(playing: false, errorKey: failure?.messageKey));
  }

  Future<void> stopAudio() async {
    await _voice.stopPlayback();
    if (!isClosed) emit(state.copyWith(playing: false));
  }

  Future<void> removeAudio() async {
    if (state.saving) return;
    emit(state.copyWith(saving: true, clearError: true));
    _showSaved(await _voice.remove(circleId, appointmentId), playing: false);
  }
}
