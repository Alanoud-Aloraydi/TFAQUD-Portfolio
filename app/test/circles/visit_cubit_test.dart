import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/features/appointments/domain/entities/visit_failures.dart';
import 'package:app/features/appointments/domain/usecases/visit_voice_note.dart';

import 'dart:async';

import 'package:app/features/appointments/domain/repositories/visit_audio.dart';
import 'package:app/features/appointments/domain/repositories/visits_repository.dart';
import 'package:app/features/appointments/domain/usecases/visits_use_case.dart';
import 'package:app/features/appointments/presentation/cubit/visit_cubit.dart';
import 'package:app/features/appointments/presentation/cubit/visit_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAudio implements VisitAudio {
  final Completer<Result<void, Failure>> permission =
      Completer<Result<void, Failure>>();
  int disposed = 0;
  int starts = 0;

  @override
  Future<Result<void, Failure>> start() {
    starts++;
    return permission.future;
  }

  @override
  Future<void> dispose() async => disposed++;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakeRepository implements VisitsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  group('VisitCubit', () {
    test('a cubit closed during the permission prompt does not emit', () async {
      final _FakeAudio audio = _FakeAudio();
      final VisitCubit cubit = VisitCubit(
        VisitsUseCase(_FakeRepository()),
        VisitVoiceNote(_FakeRepository(), audio),
        'circle-1',
        'visit-1',
      );
      final List<VisitState> emitted = <VisitState>[];
      final StreamSubscription<VisitState> subscription = cubit.stream.listen(
        emitted.add,
      );

      final Future<void> starting = cubit.startRecording();
      await cubit.close();
      audio.permission.complete(const Error(MicrophoneDeniedFailure()));
      await starting;
      await subscription.cancel();

      expect(emitted, isEmpty);
    });

    test('a denied permission shows the microphone message', () async {
      final _FakeAudio audio = _FakeAudio();
      final VisitCubit cubit = VisitCubit(
        VisitsUseCase(_FakeRepository()),
        VisitVoiceNote(_FakeRepository(), audio),
        'circle-1',
        'visit-1',
      );
      addTearDown(cubit.close);

      final Future<void> starting = cubit.startRecording();
      audio.permission.complete(const Error(MicrophoneDeniedFailure()));
      await starting;

      expect(cubit.state.errorKey, 'appointments.microphone_denied');
      expect(cubit.state.recording, isFalse);
    });

    test('a second tap during the permission prompt starts nothing', () async {
      final _FakeAudio audio = _FakeAudio();
      final VisitCubit cubit = VisitCubit(
        VisitsUseCase(_FakeRepository()),
        VisitVoiceNote(_FakeRepository(), audio),
        'circle-1',
        'visit-1',
      );
      addTearDown(cubit.close);

      final Future<void> first = cubit.startRecording();
      await cubit.startRecording();
      audio.permission.complete(const Error(MicrophoneDeniedFailure()));
      await first;

      expect(audio.starts, 1);
    });
  });
}
