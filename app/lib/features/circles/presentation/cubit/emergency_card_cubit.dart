import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/card_picture.dart';
import 'package:app/features/circles/domain/entities/emergency_card.dart';
import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/features/circles/domain/usecases/share_emergency_card.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EmergencyCardCubit extends Cubit<EmergencyCardState> {
  EmergencyCardCubit(
    this._medicalFiles,
    this._medications,
    this._share,
    this.circleId,
  ) : super(const EmergencyCardState());

  final MedicalFileUseCase _medicalFiles;
  final MedicationsUseCase _medications;
  final ShareEmergencyCard _share;
  final String circleId;
  int _revision = 0;

  Future<void> load() async {
    final int revision = ++_revision;
    emit(const EmergencyCardState());
    await (_loadCard(revision), _loadMedicines(revision)).wait;
  }

  Future<void> loadMedicines() {
    emit(state.copyWith(medicines: const EmergencyMedicinesRead()));
    return _loadMedicines(_revision);
  }

  // False when the card was not shared
  Future<bool> share(Future<CardPicture?> drawn, String title) async {
    if (state.sharing) return true;
    emit(state.copyWith(sharing: true));
    final CardPicture? picture = await drawn;
    final bool shared =
        picture != null && (await _share(picture, title)).isSuccess();
    if (!isClosed) emit(state.copyWith(sharing: false));
    return shared;
  }

  Future<void> _loadCard(int revision) async {
    final (cardResult, fileResult) = await (
      _medicalFiles.getEmergencyCard(circleId),
      _medicalFiles.getMedicalFile(circleId),
    ).wait;
    if (isClosed || revision != _revision) return;
    cardResult.when(
      (EmergencyCard card) => emit(
        state.copyWith(
          status: EmergencyCardStatus.ready,
          card: card,
          birthDate: fileResult.tryGetSuccess()?.patient.birthDate,
        ),
      ),
      (Failure failure) => emit(
        state.copyWith(
          status: EmergencyCardStatus.failure,
          messageKey: failure.messageKey,
          sessionEnded:
              failure is UnauthorizedFailure ||
              failure is SessionExpiredFailure,
        ),
      ),
    );
  }

  Future<void> _loadMedicines(int revision) async {
    final result = await _medications.getPlans(circleId);
    if (isClosed || revision != _revision) return;
    emit(
      state.copyWith(
        medicines: result.when(
          (List<MedicationPlan> plans) => EmergencyMedicinesRead(plans: plans),
          (Failure failure) =>
              EmergencyMedicinesRead(messageKey: failure.messageKey),
        ),
      ),
    );
  }
}

enum EmergencyCardStatus { loading, ready, failure }

/// The medicines or why they are missing and neither while they are read
class EmergencyMedicinesRead extends Equatable {
  const EmergencyMedicinesRead({this.plans, this.messageKey});

  final List<MedicationPlan>? plans;
  final String? messageKey;

  @override
  List<Object?> get props => [plans, messageKey];
}

class EmergencyCardState extends Equatable {
  const EmergencyCardState({
    this.status = EmergencyCardStatus.loading,
    this.card,
    this.messageKey,
    this.sessionEnded = false,
    this.birthDate,
    this.medicines = const EmergencyMedicinesRead(),
    this.sharing = false,
  });

  final EmergencyCardStatus status;
  final EmergencyCard? card;

  final String? messageKey;

  final bool sessionEnded;

  final DateTime? birthDate;

  final EmergencyMedicinesRead medicines;

  final bool sharing;

  EmergencyCardState copyWith({
    EmergencyCardStatus? status,
    EmergencyCard? card,
    String? messageKey,
    bool? sessionEnded,
    DateTime? birthDate,
    EmergencyMedicinesRead? medicines,
    bool? sharing,
  }) => EmergencyCardState(
    status: status ?? this.status,
    card: card ?? this.card,
    messageKey: messageKey ?? this.messageKey,
    sessionEnded: sessionEnded ?? this.sessionEnded,
    birthDate: birthDate ?? this.birthDate,
    medicines: medicines ?? this.medicines,
    sharing: sharing ?? this.sharing,
  );

  @override
  List<Object?> get props => [
    status,
    card,
    messageKey,
    sessionEnded,
    birthDate,
    medicines,
    sharing,
  ];
}
