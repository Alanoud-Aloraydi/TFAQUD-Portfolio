import 'dart:async';

import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/usecases/dose_answers.dart';
import 'package:app/features/medications/domain/usecases/earlier_doses.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/medications/presentation/cubit/medication_occurrences_state.dart';
import 'package:flutter/foundation.dart' show Listenable;
import 'package:flutter_bloc/flutter_bloc.dart';

class MedicationOccurrencesCubit extends Cubit<MedicationOccurrencesState> {
  MedicationOccurrencesCubit(
    this._medications, {
    this._photoChanges,
    DateTime Function()? clock,
    this._answers = const DoseAnswers(),
    this._earlierDoses = const EarlierDoses(),
  }) : _clock = clock ?? DateTime.now,
       super(MedicationOccurrencesState()) {
    _photoChanges?.addListener(_onPhotoChanged);
    _changes = _medications.changes.listen((circleId) {
      if (_ownSaves.remove(circleId)) return;
      if (circleId == _circleId) unawaited(refresh());
    });
  }

  final MedicationsUseCase _medications;
  final DateTime Function() _clock;
  final DoseAnswers _answers;
  final EarlierDoses _earlierDoses;
  final Listenable? _photoChanges;
  late final StreamSubscription<String> _changes;

  void _onPhotoChanged() => unawaited(refresh());

  String? _circleId;
  DateTime? _from;
  DateTime? _to;
  String? _planId;

  DateTime? get from => _from;

  final List<String> _ownSaves = <String>[];

  int _revision = 0;

  Future<void> load(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
    bool silent = false,
  }) async {
    final bool same = _circleId == circleId && _planId == planId;
    _circleId = circleId;
    _from = from;
    _to = to;
    _planId = planId;
    final int current = ++_revision;
    // The server refuses a range that ends before it starts
    if (to.isBefore(from)) {
      emit(
        MedicationOccurrencesState(status: MedicationOccurrencesStatus.ready),
      );
      return;
    }
    final bool showing =
        silent &&
        same &&
        (state.status == MedicationOccurrencesStatus.ready ||
            state.status == MedicationOccurrencesStatus.loadingMore);
    if (!showing) emit(MedicationOccurrencesState());
    final result = await _medications.getOccurrences(
      circleId,
      from,
      to,
      planId: planId,
    );
    if (isClosed || current != _revision) return;
    result.when(
      (items) => emit(
        MedicationOccurrencesState(
          status: MedicationOccurrencesStatus.ready,
          occurrences: items,
        ),
      ),
      (failure) => emit(
        MedicationOccurrencesState(
          status: showing
              ? MedicationOccurrencesStatus.ready
              : MedicationOccurrencesStatus.failure,
          occurrences: showing ? state.occurrences : const [],
          messageKey: showing ? null : failure.messageKey,
        ),
      ),
    );
  }

  Future<void> refresh() async {
    final circleId = _circleId;
    final from = _from;
    final to = _to;
    if (circleId == null ||
        from == null ||
        to == null ||
        state.status == MedicationOccurrencesStatus.recording) {
      return;
    }
    await load(circleId, from, to, planId: _planId, silent: true);
  }

  /// Shows the loading again unlike a refresh
  Future<void> reload() async {
    final circleId = _circleId;
    final from = _from;
    final to = _to;
    if (circleId == null || from == null || to == null) return;
    await load(circleId, from, to, planId: _planId);
  }

  bool canLoadEarlier(DateTime earliest) =>
      _from != null && earliest.isBefore(_from!);

  Future<void> loadEarlier(DateTime earliest) async {
    final circleId = _circleId;
    final currentFrom = _from;
    if (circleId == null || currentFrom == null) return;
    final window = _earlierDoses.before(currentFrom, earliest);
    if (window == null) return;
    final int current = ++_revision;
    emit(
      MedicationOccurrencesState(
        status: MedicationOccurrencesStatus.loadingMore,
        occurrences: state.occurrences,
      ),
    );
    final result = await _medications.getOccurrences(
      circleId,
      window.start,
      window.end,
      planId: _planId,
    );
    if (isClosed || current != _revision) return;
    result.when(
      (items) {
        _from = window.start;
        emit(
          MedicationOccurrencesState(
            status: MedicationOccurrencesStatus.ready,
            occurrences: [...items, ...state.occurrences],
          ),
        );
      },
      (failure) => emit(
        MedicationOccurrencesState(
          status: MedicationOccurrencesStatus.ready,
          occurrences: state.occurrences,
          messageKey: failure.messageKey,
        ),
      ),
    );
  }

  Future<String?> take(DoseOccurrence occurrence, [DateTime? takenAt]) {
    final DoseRecordDraft? draft = _answers.taken(takenAt, _clock());
    if (draft == null) {
      return Future<String?>.value('medications.future_taken_time');
    }
    return record(occurrence, draft);
  }

  // Another answer is ignored while one dose is saving
  Future<String?> record(
    DoseOccurrence occurrence,
    DoseRecordDraft record,
  ) async {
    final circleId = _circleId;
    if (circleId == null ||
        state.status == MedicationOccurrencesStatus.recording) {
      return null;
    }
    emit(
      MedicationOccurrencesState(
        status: MedicationOccurrencesStatus.recording,
        occurrences: state.occurrences,
        recordingOccurrence: occurrence,
      ),
    );
    final int current = _revision;
    _ownSaves.add(circleId);
    final result = await _medications.recordDose(circleId, occurrence, record);
    if (result.isError()) _ownSaves.remove(circleId);
    if (isClosed || current != _revision) return null;
    return result.when(
      (saved) {
        emit(
          MedicationOccurrencesState(
            status: MedicationOccurrencesStatus.ready,
            occurrences: _answers.withSaved(
              state.occurrences,
              occurrence,
              saved,
            ),
          ),
        );
        return null;
      },
      (failure) {
        emit(
          MedicationOccurrencesState(
            status: MedicationOccurrencesStatus.ready,
            occurrences: state.occurrences,
          ),
        );
        if (_answers.isStale(failure)) unawaited(reload());
        return _answers.refusalKey(failure);
      },
    );
  }

  @override
  Future<void> close() async {
    _photoChanges?.removeListener(_onPhotoChanged);
    await _changes.cancel();
    return super.close();
  }
}
