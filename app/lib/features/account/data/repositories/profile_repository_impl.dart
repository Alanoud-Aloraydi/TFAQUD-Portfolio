import 'package:app/core/network/repository_guard.dart';
import 'package:app/core/constants/cities/cities.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/device_zone.dart';
import 'package:app/features/account/data/datasources/profile_remote_data_source.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/domain/repositories/profile_repository.dart';
import 'package:multiple_result/multiple_result.dart';

class ProfileRepositoryImpl with RepositoryGuard implements ProfileRepository {
  ProfileRepositoryImpl(this._remote, this._deviceZone);

  final BaseProfileRemoteDataSource _remote;
  final DeviceZone _deviceZone;

  @override
  Future<Result<void, Failure>> saveProfile(ProfileChanges changes) =>
      guard(() async {
        final String? city = changes.city;
        await _remote.saveProfile(
          changes,
          timeZone: city == null
              ? null
              : Cities.zoneOf(city) ?? await _deviceZone.current(),
        );
      });
}
