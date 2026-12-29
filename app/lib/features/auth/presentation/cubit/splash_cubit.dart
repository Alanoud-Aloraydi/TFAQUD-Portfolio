import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SplashCubit extends Cubit<StartDestination> {
  SplashCubit(this._useCase, {this._emailLater = false})
    : super(StartDestination.checking);

  final AuthUseCase _useCase;

  /// The person chose to add the email another time
  final bool _emailLater;

  int _run = 0;

  Future<void> decide() async {
    final int run = ++_run;
    emit(StartDestination.checking);
    final result = await _useCase.restoreSession();
    if (isClosed || run != _run) return;
    emit(
      result.when(
        (SignInResult? account) =>
            account?.destination(emailLater: _emailLater) ??
            StartDestination.signIn,
        (_) => StartDestination.unavailable,
      ),
    );
  }
}
