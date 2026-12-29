import 'package:app/features/appointments/domain/entities/appointment_group.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AppointmentCompanionsCubit extends Cubit<AppointmentCompanionsState> {
  AppointmentCompanionsCubit(this._repository)
    : super(const AppointmentCompanionsState());

  final AppointmentsUseCase _repository;

  Future<void> load(String circleId) async {
    emit(const AppointmentCompanionsState());
    final result = await _repository.companions(circleId);
    if (isClosed) return;
    emit(
      result.when(
        (AppointmentCompanions companions) => AppointmentCompanionsState(
          loading: false,
          companions: companions.people,
          patientHasPhone: companions.patientHasPhone,
        ),
        (Failure failure) => AppointmentCompanionsState(
          loading: false,
          errorKey: failure.messageKey,
        ),
      ),
    );
  }
}

class AppointmentCompanionsState extends Equatable {
  const AppointmentCompanionsState({
    this.loading = true,
    this.companions = const [],
    this.patientHasPhone = true,
    this.errorKey,
  });

  final bool loading;
  final List<AppointmentCompanion> companions;
  final bool patientHasPhone;
  final String? errorKey;

  @override
  List<Object?> get props => [loading, companions, patientHasPhone, errorKey];
}
