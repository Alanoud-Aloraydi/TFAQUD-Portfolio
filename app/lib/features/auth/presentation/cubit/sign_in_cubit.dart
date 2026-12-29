import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/logins.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/sign_in_failures.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this._useCase, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now,
      super(const SignInState());

  final AuthUseCase _useCase;

  final DateTime Function() clock;

  /// The server sends six
  static const int codeLength = 6;

  static const int resendCooldownSeconds = 45;

  @override
  Future<void> close() {
    _countdown?.cancel();
    return super.close();
  }

  Timer? _countdown;

  /// The seconds count from here since the timer stops in the background
  DateTime? _resendAt;
  int _waitSeconds = 0;

  /// Counts the code requests so the answer of a request the user left is dropped
  int _attempt = 0;

  Set<IdentityProvider> get providers => _useCase.providers;

  void loginChanged(String typed) {
    emit(
      state.copyWith(
        login: Logins.clean(typed),
        showLoginError: false,
        clearError: true,
      ),
    );
  }

  void codeChanged(String digits) {
    emit(state.copyWith(code: digits, clearError: true));
  }

  void backToLogin() {
    _countdown?.cancel();
    _attempt++;
    emit(
      state.copyWith(
        status: SignInStatus.idle,
        code: '',
        resendSeconds: 0,
        clearError: true,
        clearVerificationId: true,
      ),
    );
  }

  void _startCountdown(int seconds) {
    _countdown?.cancel();
    _waitSeconds = seconds;
    _resendAt = clock().add(Duration(seconds: seconds));
    emit(state.copyWith(resendSeconds: seconds));
    _countdown = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      final int left = _secondsLeft();
      if (left == 0) timer.cancel();
      emit(state.copyWith(resendSeconds: left));
    });
  }

  /// Never more than the wait that was set since a phone clock moved back must not lengthen it
  int _secondsLeft() {
    final DateTime? end = _resendAt;
    if (end == null) return 0;
    final int millis = end.difference(clock()).inMilliseconds;
    if (millis <= 0) return 0;
    final int seconds = (millis / 1000).ceil();
    return seconds > _waitSeconds ? _waitSeconds : seconds;
  }

  Future<bool> requestCode({required String? verificationId}) async {
    final int current = ++_attempt;
    emit(
      state.copyWith(
        status: SignInStatus.sendingCode,
        code: '',
        showLoginError: false,
        clearError: true,
      ),
    );
    final result = await _useCase.requestCode(
      state.login,
      verificationId: verificationId,
    );
    if (isClosed || current != _attempt) return false;
    return result.when(
      (sent) {
        _startCountdown(
          sent.resendAfterSeconds > 0
              ? sent.resendAfterSeconds
              : SignInCubit.resendCooldownSeconds,
        );
        emit(
          state.copyWith(
            status: SignInStatus.codeSent,
            verificationId: sent.verificationId,
          ),
        );
        return true;
      },
      (failure) {
        emit(
          state.copyWith(
            status: SignInStatus.idle,
            errorKey: failure.messageKey,
            clearVerificationId: requestIsClosed(failure),
          ),
        );
        if (failure is ResendWaitFailure) _startCountdown(failure.seconds);
        return false;
      },
    );
  }

  Future<bool> sendCode({bool addingEmail = false}) async {
    if (state.busy) return false;
    emit(state.copyWith(addingEmail: addingEmail));
    if (!state.loginValid) {
      emit(state.copyWith(showLoginError: true, clearError: true));
      return false;
    }
    return requestCode(verificationId: null);
  }

  /// False when the person closed the sheet or was refused
  Future<bool> signInWith(IdentityProvider provider) async {
    if (state.busy) return false;
    emit(
      state.copyWith(
        status: SignInStatus.askingProvider,
        showLoginError: false,
        clearError: true,
      ),
    );
    final result = await _useCase.signInWith(provider);
    if (isClosed) return false;
    final SignInResult? signedIn = result.tryGetSuccess();
    emit(
      state.copyWith(
        status: signedIn == null ? SignInStatus.idle : SignInStatus.verified,
        result: signedIn,
        errorKey: result.tryGetError()?.messageKey,
      ),
    );
    return signedIn != null;
  }

  Future<bool> resendCode() async {
    if (state.resendSeconds > 0 || state.busy) return false;
    return requestCode(verificationId: state.verificationId);
  }

  Future<bool> verify() async {
    if (state.busy) return false;
    if (state.code.length != SignInCubit.codeLength) {
      emit(state.copyWith(errorKey: 'auth.code_incomplete'));
      return false;
    }
    final String? verificationId = state.verificationId;
    if (verificationId == null) {
      emit(state.copyWith(errorKey: const StartAgainFailure().messageKey));
      return false;
    }
    emit(state.copyWith(status: SignInStatus.verifying, clearError: true));
    final result = state.addingEmail
        ? await _useCase.confirmEmail(
            verificationId: verificationId,
            code: state.code,
          )
        : await _useCase.verifyCode(
            verificationId: verificationId,
            code: state.code,
          );
    if (isClosed) return false;
    return result.when(
      (signIn) {
        _countdown?.cancel();
        emit(state.copyWith(status: SignInStatus.verified, result: signIn));
        return true;
      },
      (failure) {
        emit(
          state.copyWith(
            status: SignInStatus.codeSent,
            code: '',
            errorKey: failure.messageKey,
            clearVerificationId: requestIsClosed(failure),
          ),
        );
        return false;
      },
    );
  }
}

bool requestIsClosed(Failure failure) =>
    failure is TooManyAttemptsFailure || failure is StartAgainFailure;
