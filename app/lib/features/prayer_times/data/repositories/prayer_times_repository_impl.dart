import 'package:app/features/prayer_times/data/datasources/prayer_times_remote_data_source.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_exceptions.dart';
import 'package:app/core/network/api_error_body.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_city_failure.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:app/features/prayer_times/domain/repositories/prayer_times_repository.dart';
import 'package:multiple_result/multiple_result.dart';

class PrayerTimesRepositoryImpl
    with RepositoryGuard
    implements PrayerTimesRepository {
  const PrayerTimesRepositoryImpl(this._remote);

  final PrayerTimesRemoteDataSource _remote;

  @override
  Future<Result<PrayerDay, Failure>> getToday(String circleId) => guard(
    () async => (await _remote.getToday(circleId)).day,
    failure: _prayerFailure,
  );
}

Failure _prayerFailure(Object error) => switch (apiErrorCodeOf(error)) {
  ApiErrorCodes.prayerCityUnknown => const PrayerCityUnknownFailure(),
  _ => FailureExceptions.getException(error),
};
