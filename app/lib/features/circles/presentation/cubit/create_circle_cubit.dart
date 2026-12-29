import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/complete_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_self_circle.dart';
import 'package:app/features/circles/domain/entities/received_circle_request.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/presentation/cubit/create_circle_state.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:multiple_result/multiple_result.dart';

class CreateCircleCubit extends Cubit<CreateCircleState> {
  CreateCircleCubit(
    this._circles,
    this._requests,
    this._myCircles, {
    required this.flow,
    this.request,
  }) : super(
         CreateCircleState(
           accountLoad: flow == CircleFlow.patient
               ? AccountLoad.notNeeded
               : AccountLoad.loading,
         ),
       );

  final CirclesUseCase _circles;
  final CircleRequestsUseCase _requests;

  final MyCirclesUseCase _myCircles;

  final CircleFlow flow;

  final ReceivedCircleRequest? request;

  bool endedSession(Failure failure) =>
      failure is UnauthorizedFailure || failure is SessionExpiredFailure;

  Future<void> loadAccount() async {
    if (flow == CircleFlow.patient) return;
    emit(state.copyWith(accountLoad: AccountLoad.loading));
    final result = await _circles.getAccount();
    if (isClosed) return;
    result.when(
      (account) {
        emit(state.copyWith(account: account, accountLoad: AccountLoad.loaded));
        if (account.hasOwnCircle) _myCircles.notifyCirclesChanged();
      },
      (failure) => emit(
        state.copyWith(
          accountLoad: AccountLoad.failed,
          sessionEnded: endedSession(failure),
        ),
      ),
    );
  }

  void choosePreset(NamePreset preset) {
    emit(state.copyWith(namePreset: preset, clearError: true));
  }

  void customNameChanged(String value) {
    emit(state.copyWith(customName: value, clearError: true));
  }

  void birthDateChanged(DateTime value) {
    emit(state.copyWith(birthDate: value, clearError: true));
  }

  void cityChanged(String value) {
    emit(state.copyWith(city: value, clearError: true));
  }

  void patientFirstNameChanged(String value) {
    emit(state.copyWith(patientFirstName: value, clearError: true));
  }

  void patientLastNameChanged(String value) {
    emit(state.copyWith(patientLastName: value, clearError: true));
  }

  bool _finishCreate(
    Result<(CareCircleSummary, CircleAppMode), Failure> result,
  ) {
    return result.when(
      (data) {
        final (CareCircleSummary circle, CircleAppMode mode) = data;
        _myCircles.notifyCirclesChanged(select: circle.id);
        emit(
          state.copyWith(
            status: CreateStatus.created,
            switchToSimplified: mode == CircleAppMode.simplified,
          ),
        );
        return true;
      },
      (failure) {
        // The first try may be saved with its answer lost
        if (failure is AlreadyHasCircleFailure) {
          _myCircles.notifyCirclesChanged();
        }
        emit(
          state.copyWith(
            status: CreateStatus.idle,
            errorKey: failure.messageKey,
            sessionEnded: endedSession(failure),
          ),
        );
        return false;
      },
    );
  }

  Future<bool> create({String presetName = ''}) async {
    if (state.busy || state.status == CreateStatus.created) return false;
    if (state.alreadyHasCircle) {
      emit(state.copyWith(errorKey: 'circles.already_has_circle'));
      return false;
    }
    final String name = state.namePreset == NamePreset.other
        ? state.customName.trim()
        : presetName.trim();
    final DateTime? birthDate = state.patientBirthDate;
    final String? city = state.patientCity;
    final bool nameMissing = flow == CircleFlow.patient
        ? !state.patientNamesComplete
        : name.isEmpty;
    if (nameMissing || birthDate == null || city == null) {
      emit(state.copyWith(showErrors: true));
      return false;
    }
    final ReceivedCircleRequest? asked = request;
    if (flow == CircleFlow.approved && asked == null) {
      emit(state.copyWith(errorKey: 'error.invalid_data'));
      return false;
    }
    emit(
      state.copyWith(
        status: CreateStatus.saving,
        clearError: true,
        showErrors: false,
      ),
    );
    final result = await _create(
      name: name,
      birthDate: birthDate,
      city: city,
      request: asked,
    );
    if (isClosed) return false;
    return _finishCreate(result);
  }

  Future<Result<(CareCircleSummary, CircleAppMode), Failure>> _create({
    required String name,
    required DateTime birthDate,
    required String city,
    required ReceivedCircleRequest? request,
  }) async => switch (flow) {
    CircleFlow.self => _detailed(
      await _circles.createSelfCircle(
        NewSelfCircle(name: name, birthDate: birthDate, city: city),
      ),
    ),
    CircleFlow.patient => _detailed(
      await _circles.createPatientCircle(
        NewPatientCircle(
          patientFirstName: state.patientFirstName.trim(),
          patientLastName: state.patientLastName.trim(),
          birthDate: birthDate,
          city: city,
        ),
      ),
    ),
    CircleFlow.approved => await _requests.completeRequest(
      request!.id,
      CompleteCircleRequest(name: name, birthDate: birthDate, city: city),
    ),
  };
}

Result<(CareCircleSummary, CircleAppMode), Failure> _detailed(
  Result<CareCircleSummary, Failure> result,
) => result.when(
  (circle) => Success((circle, CircleAppMode.detailed)),
  (failure) => Error(failure),
);

const int maxCustomNameLength = 30;
