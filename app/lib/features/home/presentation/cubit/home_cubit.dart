import 'package:app/core/media/photo_repository.dart';

import 'dart:async';

import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/features/account/domain/usecases/signed_in_phone.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/home/presentation/cubit/home_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(
    this._myCircles, {
    required this._phone,
    required this._photos,
    required this._shownClock,
  }) : super(const HomeState()) {
    _changes = _myCircles.changes.listen((select) => refresh(select: select));
    _photos.changes.addListener(_onPhotoChanged);
  }

  final MyCirclesUseCase _myCircles;
  final SignedInPhone _phone;
  final PhotoCache _photos;
  final ShownCircleClock _shownClock;
  late final StreamSubscription<String?> _changes;

  int _revision = 0;
  bool _selecting = false;

  void _onPhotoChanged() => unawaited(refresh());

  @override
  void emit(HomeState state) {
    super.emit(state);
    final String? zone = state.selectedCircle?.timeZone;
    if (zone != null) _shownClock.show(zone);
  }

  @override
  Future<void> close() async {
    _photos.changes.removeListener(_onPhotoChanged);
    await _changes.cancel();
    return super.close();
  }

  Future<void> load({String? select}) async {
    final int revision = ++_revision;
    emit(const HomeState());
    final result = await _myCircles.getMyCircles();
    if (isClosed || revision != _revision) return;
    await result.when(
      (MyCircles data) => _show(data, revision, select),
      (Failure failure) async => emit(
        HomeState(
          status: _ended(failure) ? HomeStatus.signIn : HomeStatus.failure,
          messageKey: failure.messageKey,
        ),
      ),
    );
  }

  // What is shown stays when a quiet read fails
  Future<void> refresh({String? select}) async {
    if (state.status != HomeStatus.ready) return load(select: select);
    final int revision = ++_revision;
    final result = await _myCircles.getMyCircles();
    if (isClosed || revision != _revision) return;
    await result.when((MyCircles data) => _show(data, revision, select), (
      Failure failure,
    ) async {
      if (!_ended(failure)) return;
      emit(
        HomeState(status: HomeStatus.signIn, messageKey: failure.messageKey),
      );
    });
  }

  // The app came back or the person pulled so the phone is read again too
  Future<void> renew() {
    _photos.invalidateCache();
    unawaited(_phone.refresh());
    return refresh();
  }

  bool _ended(Failure failure) =>
      failure is UnauthorizedFailure || failure is SessionExpiredFailure;

  Future<void> _show(MyCircles data, int revision, String? preferred) async {
    if (!data.profileComplete) {
      emit(const HomeState(status: HomeStatus.onboarding));
      return;
    }
    final String? saved = _myCircles.selectedCircle(data.accountId);
    final String? selected = _circleToShow(data, preferred, saved);
    if (selected != null && selected != saved) {
      // A preference write failure must not hide authorized circles
      await _myCircles.selectCircle(data.accountId, selected);
      if (isClosed || revision != _revision) return;
    }
    unawaited(_phone.keep(data.accountId, data.circles));
    emit(
      HomeState(
        status: HomeStatus.ready,
        data: data,
        selectedCircleId: selected,
      ),
    );
  }

  String? _circleToShow(MyCircles data, String? preferred, String? saved) {
    for (final String? id in <String?>[preferred, saved]) {
      if (data.circles.any((circle) => circle.id == id)) return id;
    }
    return data.circles.firstOrNull?.id;
  }

  Future<void> selectCircle(String id) async {
    final MyCircles? data = state.data;
    if (_selecting ||
        data == null ||
        state.selectedCircleId == id ||
        !data.circles.any((circle) => circle.id == id)) {
      return;
    }
    _selecting = true;
    final int revision = _revision;
    final result = await _myCircles.selectCircle(data.accountId, id);
    _selecting = false;
    if (isClosed || revision != _revision) return;
    final Failure? failure = result.tryGetError();
    emit(
      HomeState(
        status: HomeStatus.ready,
        data: data,
        selectedCircleId: failure == null ? id : state.selectedCircleId,
        messageKey: failure?.messageKey,
      ),
    );
  }
}
