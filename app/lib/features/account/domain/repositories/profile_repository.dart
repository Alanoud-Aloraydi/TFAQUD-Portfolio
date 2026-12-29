import 'package:app/core/errors/failure.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:multiple_result/multiple_result.dart';

abstract class ProfileRepository {
  Future<Result<void, Failure>> saveProfile(ProfileChanges changes);
}
