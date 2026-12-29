import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/calendar_sync/domain/usecases/calendar_choices.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Null until the choice is read
class CalendarSyncCubit extends Cubit<CalendarChoice?> {
  CalendarSyncCubit(this._choices, this._circleIds) : super(null);

  final CalendarChoices _choices;
  final List<String> _circleIds;
  bool _asking = false;

  Future<void> load() async {
    final CalendarChoice choice = await _choices.read(_circleIds);
    if (!isClosed) emit(choice);
  }

  // Asks the person first and then the phone
  Future<void> turnOn(Future<bool> Function() agreed) async {
    if (_asking || state?.chosen != false) return;
    _asking = true;
    final AppPermission? access = await agreed()
        ? await _choices.askPermission()
        : null;
    _asking = false;
    if (isClosed || access == null || state?.chosen != false) return;
    emit((access: access, chosen: access.usable));
    if (access.usable) await _choices.choose(_circleIds, on: true);
  }

  Future<void> turnOff() async {
    final CalendarChoice? choice = state;
    if (_asking || choice == null || !choice.chosen) return;
    emit((access: choice.access, chosen: false));
    await _choices.choose(_circleIds, on: false);
  }
}
