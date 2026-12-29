import 'package:app/core/errors/data_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/logins.dart';
import 'package:app/core/utils/saudi_mobile.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/domain/usecases/profile_use_case.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:multiple_result/multiple_result.dart';

class SaveAccountProfile {
  const SaveAccountProfile(this._profile, this._myCircles);

  final ProfileUseCase _profile;
  final MyCirclesUseCase _myCircles;

  Future<Result<AccountSummary, Failure>> call(
    AccountSummary current,
    ProfileChanges typed,
  ) async {
    final ProfileChanges changes = _changed(current, typed);
    final String? invalid = _invalid(changes);
    if (invalid != null) return Error(ValidationFailure(invalid));
    final result = await _profile.saveProfile(changes);
    return result.when((_) {
      _myCircles.notifyCirclesChanged();
      return Success(
        AccountSummary(
          firstName: changes.firstName,
          lastName: changes.lastName,
          displayName: changes.displayName,
          email: current.email,
          username: changes.username ?? current.username,
          phoneNumber: changes.phoneNumber ?? current.phoneNumber,
          patientCircleId: current.patientCircleId,
          birthDate: current.birthDate,
          city: changes.city ?? current.city,
          avatarCode: current.avatarCode,
        ),
      );
    }, Error.new);
  }

  // An unchanged city is not sent as it would reset the zone chosen on the circle file
  static ProfileChanges _changed(AccountSummary current, ProfileChanges typed) {
    final String? username = typed.username;
    final bool sameUsername = username == (current.username ?? '');
    return ProfileChanges(
      firstName: typed.firstName.trim(),
      lastName: typed.lastName.trim(),
      displayName: typed.displayName.trim(),
      city: typed.city == current.city ? null : typed.city,
      username: sameUsername ? null : username,
      phoneNumber: typed.phoneNumber == current.phoneNumber
          ? null
          : typed.phoneNumber,
    );
  }

  static String? _invalid(ProfileChanges changes) {
    if (changes.firstName.isEmpty ||
        changes.lastName.isEmpty ||
        changes.displayName.isEmpty) {
      return 'common.field_required';
    }
    if (changes.username case final String username
        when !Logins.isUsername(username)) {
      return 'account.username_invalid';
    }
    final String phone = changes.phoneNumber ?? '';
    return phone.isEmpty || SaudiMobile.isValid(SaudiMobile.national(phone))
        ? null
        : 'auth.phone_hint';
  }
}
