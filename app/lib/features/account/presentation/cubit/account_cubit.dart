import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/domain/usecases/delete_account.dart';
import 'package:app/features/account/domain/usecases/load_account.dart';
import 'package:app/features/account/domain/usecases/save_account_profile.dart';
import 'package:app/features/account/presentation/cubit/account_state.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AccountCubit extends Cubit<AccountState> {
  AccountCubit(
    this._requests, {
    required this._loadAccount,
    required this._saveProfile,
    required this._deleteAccount,
  }) : super(const AccountState());

  final CircleRequestsUseCase _requests;
  final LoadAccount _loadAccount;
  final SaveAccountProfile _saveProfile;
  final DeleteAccount _deleteAccount;

  int _revision = 0;

  bool _endsSession(Failure failure) =>
      failure is UnauthorizedFailure || failure is SessionExpiredFailure;

  Future<void> load() async {
    final int current = ++_revision;
    if (state.status != AccountStatus.ready) {
      emit(state.copyWith(status: AccountStatus.loading, clearMessages: true));
    }
    final result = await _loadAccount();
    if (isClosed || current != _revision) return;
    result.when(
      (AccountOverview overview) => emit(
        state.copyWith(
          status: AccountStatus.ready,
          account: overview.account,
          circles: overview.circles ?? state.circles,
          sent: overview.waiting ?? state.sent,
        ),
      ),
      (Failure failure) {
        if (state.status == AccountStatus.ready) {
          emit(
            state.copyWith(
              errorKey: failure.messageKey,
              sessionEnded: _endsSession(failure),
            ),
          );
          return;
        }
        emit(
          AccountState(
            status: AccountStatus.failure,
            messageKey: failure.messageKey,
            sessionEnded: _endsSession(failure),
          ),
        );
      },
    );
  }

  /// The message of what went wrong or null once it is saved
  Future<String?> saveProfile(ProfileChanges changes) async {
    final AccountSummary? current = state.account;
    if (current == null) return 'common.field_required';
    final result = await _saveProfile(current, changes);
    if (isClosed) return null;
    return result.when(
      (AccountSummary saved) {
        emit(state.copyWith(account: saved, noticeKey: 'account.saved'));
        return null;
      },
      (Failure failure) {
        if (_endsSession(failure)) emit(state.copyWith(sessionEnded: true));
        return failure.messageKey;
      },
    );
  }

  Future<bool> cancelRequest(String id) async {
    if (state.busyIds.contains(id)) return false;
    emit(
      state.copyWith(
        busyIds: <String>{...state.busyIds, id},
        clearMessages: true,
      ),
    );
    final result = await _requests.cancelRequest(id);
    if (isClosed) return false;
    final Set<String> busy = <String>{...state.busyIds}..remove(id);
    return result.when(
      (_) {
        emit(
          state.copyWith(
            busyIds: busy,
            sent: <SentCircleRequest>[
              for (final SentCircleRequest sent in state.sent)
                if (sent.id != id) sent,
            ],
            noticeKey: 'account.request_canceled',
          ),
        );
        return true;
      },
      (Failure failure) {
        emit(
          state.copyWith(
            busyIds: busy,
            errorKey: failure.messageKey,
            sessionEnded: _endsSession(failure),
          ),
        );
        if (failure is RequestUnavailableFailure) load();
        return false;
      },
    );
  }

  void messagesShown() => emit(state.copyWith(clearMessages: true));

  void startDelete() {
    if (state.deleting) return;
    emit(
      state.copyWith(
        deletePrompt: DeletePrompt.confirm,
        deletion: const AccountDeletion(),
        clearMessages: true,
      ),
    );
  }

  void cancelDelete() {
    emit(
      state.copyWith(
        deletePrompt: DeletePrompt.none,
        deletion: const AccountDeletion(),
      ),
    );
  }

  Future<void> confirmDelete() => _runDelete(const AccountDeletion());

  Future<void> choosePatient(PatientChoice choice) =>
      _runDelete(state.deletion.copyWith(patientChoice: choice));

  Future<void> confirmLastManager() =>
      _runDelete(state.deletion.copyWith(deleteLastManagedCircles: true));

  Future<void> _runDelete(AccountDeletion deletion) async {
    if (state.deleting) return;
    emit(
      state.copyWith(
        deleting: true,
        deletion: deletion,
        deletePrompt: DeletePrompt.none,
        clearMessages: true,
      ),
    );
    final result = await _deleteAccount(deletion);
    if (isClosed) return;
    if (result.isSuccess()) {
      emit(state.copyWith(deleting: false, signedOut: true));
      return;
    }
    final Failure failure = result.tryGetError()!;
    emit(
      state.copyWith(
        deleting: false,
        deletePrompt: switch (failure) {
          PatientChoiceRequiredFailure() => DeletePrompt.patientChoice,
          LastManagerFailure() => DeletePrompt.lastManager,
          _ => DeletePrompt.none,
        },
        errorKey:
            failure is PatientChoiceRequiredFailure ||
                failure is LastManagerFailure
            ? null
            : failure.messageKey,
        sessionEnded: _endsSession(failure),
      ),
    );
  }
}
