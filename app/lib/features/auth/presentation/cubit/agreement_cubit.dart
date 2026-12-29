import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AgreementCubit extends Cubit<AgreementState> {
  AgreementCubit(this._useCase) : super(const AgreementState());

  final AuthUseCase _useCase;

  Future<void> agree() async {
    if (state.sending || state.result != null) return;
    emit(const AgreementState(sending: true));
    final result = await _useCase.agreeToPolicy();
    if (isClosed) return;
    emit(
      AgreementState(
        result: result.tryGetSuccess(),
        errorKey: result.tryGetError()?.messageKey,
      ),
    );
  }
}

class AgreementState extends Equatable {
  const AgreementState({this.sending = false, this.result, this.errorKey});

  final bool sending;

  /// Set once the server recorded the agreement
  final SignInResult? result;

  final String? errorKey;

  @override
  List<Object?> get props => <Object?>[sending, result, errorKey];
}
