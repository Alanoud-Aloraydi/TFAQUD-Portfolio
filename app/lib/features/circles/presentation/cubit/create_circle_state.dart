import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:equatable/equatable.dart';

export 'package:app/features/circles/presentation/cubit/circle_flow.dart';

class CreateCircleState extends Equatable {
  const CreateCircleState({
    this.account,
    this.accountLoad = AccountLoad.loading,
    this.namePreset = NamePreset.care,
    this.customName = '',
    this.patientFirstName = '',
    this.patientLastName = '',
    this.birthDate,
    this.city,
    this.showErrors = false,
    this.status = CreateStatus.idle,
    this.errorKey,
    this.sessionEnded = false,
    this.switchToSimplified = false,
  });

  final AccountSummary? account;
  final AccountLoad accountLoad;

  final NamePreset namePreset;
  final String customName;

  final String patientFirstName;
  final String patientLastName;

  final DateTime? birthDate;
  final String? city;

  final bool showErrors;

  final CreateStatus status;

  final String? errorKey;

  final bool sessionEnded;

  final bool switchToSimplified;

  @override
  List<Object?> get props => createCircleProps(this);
}

enum CreateStatus { idle, saving, created }

enum NamePreset { care, health, circle, other }

enum AccountLoad { loading, loaded, failed, notNeeded }

extension CreateCircleQuestions on CreateCircleState {
  String? get fullName => account?.fullName;

  bool get alreadyHasCircle => account?.hasOwnCircle ?? false;

  bool get waitingForAccount => accountLoad == AccountLoad.loading;

  bool get busy => waitingForAccount || status == CreateStatus.saving;

  bool get patientNamesComplete =>
      patientFirstName.trim().isNotEmpty && patientLastName.trim().isNotEmpty;

  bool get ownBasicsSaved => account?.hasBasics ?? false;

  bool get asksBasics => !ownBasicsSaved;

  DateTime? get patientBirthDate =>
      ownBasicsSaved ? account!.birthDate : birthDate;

  String? get patientCity => ownBasicsSaved ? account!.city : city;
}

extension CreateCircleCopy on CreateCircleState {
  CreateCircleState copyWith({
    AccountSummary? account,
    AccountLoad? accountLoad,
    NamePreset? namePreset,
    String? customName,
    String? patientFirstName,
    String? patientLastName,
    DateTime? birthDate,
    String? city,
    bool? showErrors,
    CreateStatus? status,
    String? errorKey,
    bool clearError = false,
    bool? sessionEnded,
    bool? switchToSimplified,
  }) {
    return CreateCircleState(
      account: account ?? this.account,
      accountLoad: accountLoad ?? this.accountLoad,
      namePreset: namePreset ?? this.namePreset,
      customName: customName ?? this.customName,
      patientFirstName: patientFirstName ?? this.patientFirstName,
      patientLastName: patientLastName ?? this.patientLastName,
      birthDate: birthDate ?? this.birthDate,
      city: city ?? this.city,
      showErrors: showErrors ?? this.showErrors,
      status: status ?? this.status,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      sessionEnded: sessionEnded ?? this.sessionEnded,
      switchToSimplified: switchToSimplified ?? this.switchToSimplified,
    );
  }
}

List<Object?> createCircleProps(CreateCircleState state) => <Object?>[
  state.account,
  state.accountLoad,
  state.namePreset,
  state.customName,
  state.patientFirstName,
  state.patientLastName,
  state.birthDate,
  state.city,
  state.showErrors,
  state.status,
  state.errorKey,
  state.sessionEnded,
  state.switchToSimplified,
];
