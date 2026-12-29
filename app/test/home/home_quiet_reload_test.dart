import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/core/network/repository_guard.dart';

import 'dart:async';

import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/appointments/presentation/cubit/appointments_cubit.dart';
import 'package:app/features/appointments/presentation/cubit/appointments_loading.dart';
import 'package:flutter_test/flutter_test.dart';

class _Appointments extends Fake
    with RepositoryGuard
    implements AppointmentsRepository {
  final StreamController<String> changed = StreamController<String>.broadcast();

  bool offline = false;

  List<CareAppointment> saved = const <CareAppointment>[];

  @override
  Stream<String> get changes => changed.stream;

  @override
  Future<Result<List<CareAppointment>, Failure>> appointments(
    String circleId,
  ) => guard(() async {
    if (offline) throw Exception('offline');
    return saved;
  });
}

void main() {
  group('HomeQuietReload', () {
    test('a quiet load never shows the loading state', () async {
      final cubit = AppointmentsCubit(AppointmentsUseCase(_Appointments()));
      addTearDown(cubit.close);
      await cubit.load('circle-1');
      final states = <AppointmentsLoadStatus>[];
      final listening = cubit.stream.listen((s) => states.add(s.status));
      addTearDown(listening.cancel);

      await cubit.load('circle-1', silent: true);
      expect(states, isNot(contains(AppointmentsLoadStatus.loading)));

      await cubit.load('circle-2', silent: true);
      expect(states, contains(AppointmentsLoadStatus.loading));
    });

    test('a change saved elsewhere reads the list again quietly', () async {
      final repository = _Appointments();
      final cubit = AppointmentsCubit(AppointmentsUseCase(repository));
      addTearDown(cubit.close);
      await cubit.load('circle-1');
      final states = <AppointmentsLoadStatus>[];
      final listening = cubit.stream.listen((s) => states.add(s.status));
      addTearDown(listening.cancel);

      final visit = CareAppointment(
        id: 'v-1',
        specialty: 'عيادة السكري',
        kind: AppointmentKind.followUp,
        otherKind: null,
        scheduledOn: DateTime(2026, 11, 10),
        time: '10:00',
        place: 'clinic',
        remoteMethod: null,
        companions: const <AppointmentCompanion>[],
        status: AppointmentStatus.scheduled,
        updatedAt: DateTime.utc(2026, 11, 9),
      );
      repository.saved = <CareAppointment>[visit];
      repository.changed.add('circle-1');
      await pumpEventQueue();

      expect(states, [AppointmentsLoadStatus.ready]);
      expect(cubit.state.appointments, <CareAppointment>[visit]);
    });

    test('a quiet load after a failure still shows the failure', () async {
      final repository = _Appointments()..offline = true;
      final cubit = AppointmentsCubit(AppointmentsUseCase(repository));
      addTearDown(cubit.close);
      await cubit.load('circle-1');
      expect(cubit.state.status, AppointmentsLoadStatus.failure);

      await cubit.load('circle-1', silent: true);

      expect(cubit.state.status, AppointmentsLoadStatus.failure);
    });
  });
}
