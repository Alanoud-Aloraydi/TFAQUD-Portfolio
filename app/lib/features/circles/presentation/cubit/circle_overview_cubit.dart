import 'package:app/features/circles/domain/entities/edit_access.dart';
import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';

import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/manage_circle_members.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/circles/presentation/cubit/circle_overview_state.dart';
import 'package:flutter/foundation.dart' show Listenable;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:multiple_result/multiple_result.dart';

class CircleOverviewCubit extends Cubit<CircleOverviewState> {
  CircleOverviewCubit(
    this._circles,
    this.circleId, {
    required this._medicalFiles,
    required this._myCircles,
    this._photoChanges,
  }) : _members = ManageCircleMembers(_circles),
       super(const CircleOverviewState()) {
    _saves = _medicalFiles.medicalFileSaves(circleId).listen(_takeSaved);
    _photoChanges?.addListener(_onPhotoChanged);
  }

  final CirclesUseCase _circles;
  final MedicalFileUseCase _medicalFiles;

  final String circleId;

  final ManageCircleMembers _members;

  final Listenable? _photoChanges;
  final MyCirclesUseCase _myCircles;

  Future<String?> rename(String name) async {
    final String? failed = await _act(
      () => _circles.renameCircle(circleId, name),
    );
    if (failed == null) _myCircles.notifyCirclesChanged();
    return failed;
  }

  late final StreamSubscription<MedicalFile> _saves;

  void _onPhotoChanged() => unawaited(load());

  int _saveCount = 0;
  MedicalFile? _lastSaved;

  int _revision = 0;

  Future<void> load() async {
    final int current = ++_revision;
    final int saves = _saveCount;
    if (state.status == CircleOverviewStatus.failure) {
      emit(const CircleOverviewState());
    }
    final (result, fileResult) = await (
      _circles.getCircleOverview(circleId),
      _medicalFiles.getMedicalFile(circleId),
    ).wait;
    if (isClosed || current != _revision) return;
    if (result.isError()) {
      emit(
        CircleOverviewState(
          status: CircleOverviewStatus.failure,
          errorKey: result.tryGetError()!.messageKey,
        ),
      );
      return;
    }
    emit(
      CircleOverviewState(
        status: CircleOverviewStatus.ready,
        overview: result.tryGetSuccess()!,
        medicalFile: saves == _saveCount
            ? fileResult.tryGetSuccess()
            : _lastSaved,
        acting: state.acting,
      ),
    );
  }

  void _takeSaved(MedicalFile file) {
    _saveCount++;
    _lastSaved = file;
    final CircleOverviewState current = state;
    if (isClosed || current.status != CircleOverviewStatus.ready) return;
    emit(current.copyWith(medicalFile: file));
    if (current.medicalFile?.patient != file.patient) {
      unawaited(_refreshCircle());
    }
  }

  Future<void> _refreshCircle() async {
    final int current = ++_revision;
    final result = await _circles.getCircleOverview(circleId);
    if (isClosed ||
        current != _revision ||
        result.isError() ||
        state.status != CircleOverviewStatus.ready) {
      return;
    }
    emit(state.copyWith(overview: result.tryGetSuccess()));
  }

  Future<String?> _act(
    Future<Result<void, Failure>> Function() call, {
    bool reload = true,
  }) async {
    if (state.acting || state.status != CircleOverviewStatus.ready) {
      return null;
    }
    emit(state.copyWith(acting: true));
    final Result<void, Failure> result = await call();
    if (isClosed) return null;
    emit(state.copyWith(acting: false));
    final Failure? failure = result.tryGetError();
    if ((failure == null && reload) || _members.outdatedBy(failure)) {
      await load();
    }
    return failure?.messageKey;
  }

  Future<String?> invite(String nationalNumber) =>
      _act(() => _members.invite(circleId, nationalNumber));

  Future<String?> resendInvitation(String invitationId) =>
      _act(() => _circles.resendManagerInvitation(circleId, invitationId));

  Future<String?> cancelInvitation(String invitationId) =>
      _act(() => _circles.cancelManagerInvitation(circleId, invitationId));

  Future<String?> setMemberEditAccess(
    String accountId, {
    required CareArea area,
    required bool allowed,
  }) => _act(
    () => _circles.setMemberEditAccess(
      circleId,
      accountId,
      area: area,
      allowed: allowed,
    ),
  );

  Future<String?> handOverLeadership(String accountId) =>
      _act(() => _circles.handOverLeadership(circleId, accountId));

  Future<String?> removeMember(String accountId) =>
      _act(() => _circles.removeMember(circleId, accountId));

  Future<String?> leave({required bool confirmDelete}) => _act(
    () => _circles.leaveCircle(circleId, confirmDelete: confirmDelete),
    reload: false,
  );

  @override
  Future<void> close() async {
    _photoChanges?.removeListener(_onPhotoChanged);
    await _saves.cancel();
    return super.close();
  }
}
