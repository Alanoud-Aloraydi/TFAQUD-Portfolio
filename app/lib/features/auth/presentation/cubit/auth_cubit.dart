import 'package:app/core/errors/storage_failures.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._useCase) : super(AuthInitialState());

  final AuthUseCase _useCase;

  Future<void> signOut() async {
    if (state is AuthLoadingState) return;
    emit(AuthLoadingState());
    final result = await _useCase.signOut();
    if (isClosed) return;
    emit(
      result.when(
        (_) => const AuthSignedOutState(),
        (failure) => failure is StorageFailure
            ? AuthErrorState(messageKey: failure.messageKey)
            : const AuthSignedOutState(serverConfirmed: false),
      ),
    );
  }
}

class AuthInitialState extends AuthState {}

class AuthSignedOutState extends AuthState {
  const AuthSignedOutState({this.serverConfirmed = true});

  final bool serverConfirmed;

  @override
  List<Object?> get props => [serverConfirmed];
}

class AuthErrorState extends AuthState {
  const AuthErrorState({required this.messageKey});

  final String messageKey;

  @override
  List<Object?> get props => [messageKey];
}

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthLoadingState extends AuthState {}
