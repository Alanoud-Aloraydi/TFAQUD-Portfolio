import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/core/network/repository_guard.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:app/features/appointments/data/datasources/appointment_remote_data_source.dart';
import 'package:app/features/appointments/data/datasources/visit_remote_data_source.dart';
import 'package:app/features/appointments/data/models/appointment_model.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/appointment_group.dart';
import 'package:app/features/appointments/domain/entities/appointment_outcome.dart';
import 'package:app/features/appointments/domain/entities/visit_paper.dart';
import 'package:app/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:app/features/appointments/domain/repositories/visits_repository.dart';

class AppointmentsRepositoryImpl
    with RepositoryGuard
    implements AppointmentsRepository {
  AppointmentsRepositoryImpl(this._remote);

  final AppointmentRemoteDataSource _remote;

  final StreamController<String> _changes =
      StreamController<String>.broadcast();

  @override
  Stream<String> get changes => _changes.stream;

  @override
  Future<Result<List<CareAppointment>, Failure>> appointments(
    String circleId,
  ) => guard(() async {
    final values = await _remote.appointments(circleId);
    return values
        .map(
          (item) => AppointmentModel.tryFromJson(item as Map<String, dynamic>),
        )
        .nonNulls
        .toList();
  });

  @override
  Future<Result<AppointmentCompanions, Failure>> companions(String circleId) =>
      guard(() async => companionsFromJson(await _remote.companions(circleId)));

  @override
  Future<Result<CareAppointment, Failure>> create(
    String circleId,
    AppointmentDraft draft,
  ) => _saved(circleId, () => _remote.create(circleId, draft));

  @override
  Future<Result<CareAppointment, Failure>> revise(
    String circleId,
    CareAppointment appointment,
    AppointmentDraft draft,
  ) => _saved(circleId, () => _remote.revise(circleId, appointment, draft));

  @override
  Future<Result<CareAppointment, Failure>> setStatus(
    String circleId,
    CareAppointment appointment,
    AppointmentStatus status,
  ) => _saved(circleId, () => _remote.setStatus(circleId, appointment, status));

  @override
  Future<Result<CareAppointment, Failure>> changeOutcome(
    String circleId,
    CareAppointment appointment,
    AppointmentOutcome outcome,
  ) => _saved(
    circleId,
    () => _remote.changeOutcome(circleId, appointment, outcome),
  );

  Future<Result<CareAppointment, Failure>> _saved(
    String circleId,
    Future<Map<String, dynamic>> Function() save,
  ) async {
    final Result<CareAppointment, Failure> result = await guard(
      () async => _appointment(await save()),
    );
    if (result.isSuccess()) _changes.add(circleId);
    return result;
  }

  static CareAppointment _appointment(Map<String, dynamic> data) {
    final json = data['appointment'] as Map<String, dynamic>;
    return AppointmentModel.tryFromJson(json) ??
        (throw const FormatException('Unknown appointment status'));
  }
}

AppointmentCompanions companionsFromJson(Map<String, dynamic> body) =>
    AppointmentCompanions(<AppointmentCompanion>[
      for (final Object? item in body['companions'] as List<dynamic>)
        AppointmentModel.companionFromJson(item! as Map<String, dynamic>),
    ], patientHasPhone: body['patient_has_account'] as bool? ?? true);

class VisitsRepositoryImpl with RepositoryGuard implements VisitsRepository {
  VisitsRepositoryImpl(this._remote);

  final VisitRemoteDataSource _remote;

  @override
  Future<Result<VisitPaper?, Failure>> get(String circleId, String id) => guard(
    () async => VisitModel.fromJson((await _remote.get(circleId, id))['visit']),
  );

  @override
  Future<Result<VisitPaper, Failure>> save(
    String circleId,
    String id,
    VisitPaperDraft draft,
  ) => guard(
    () async => VisitModel.fromJson(
      (await _remote.save(circleId, id, VisitModel.toJson(draft)))['visit'],
    )!,
  );

  @override
  Future<Result<Uint8List, Failure>> audio(String circleId, String id) =>
      guard(() => _remote.audio(circleId, id));

  @override
  Future<Result<VisitPaper, Failure>> saveAudio(
    String circleId,
    String id,
    Uint8List bytes,
  ) => guard(
    () async => VisitModel.fromJson(
      (await _remote.saveAudio(circleId, id, bytes))['visit'],
    )!,
  );

  @override
  Future<Result<VisitPaper, Failure>> removeAudio(String circleId, String id) =>
      guard(
        () async => VisitModel.fromJson(
          (await _remote.removeAudio(circleId, id))['visit'],
        )!,
      );
}

class VisitModel {
  const VisitModel._();

  static VisitPaper? fromJson(Object? value) {
    if (value == null) return null;
    final json = value as Map<String, dynamic>;
    return VisitPaper(
      summary: json['summary'] as String?,
      recommendations: json['recommendations'] as String?,
      followUp: json['follow_up'] as String?,
      hasAudio: json['has_audio'] as bool,
    );
  }

  static Map<String, dynamic> toJson(VisitPaperDraft draft) => {
    'summary': draft.summary,
    'recommendations': draft.recommendations,
    'follow_up': draft.followUp,
  };
}
