import 'package:app/core/errors/failure.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/domain/repositories/profile_repository.dart';
import 'package:multiple_result/multiple_result.dart';

class ProfileUseCase {
  ProfileUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Result<void, Failure>> saveProfile(ProfileChanges changes) =>
      _repository.saveProfile(changes);
}
