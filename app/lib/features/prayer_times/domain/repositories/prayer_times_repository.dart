import 'package:app/core/errors/failure.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:multiple_result/multiple_result.dart';

abstract class PrayerTimesRepository {
  Future<Result<PrayerDay, Failure>> getToday(String circleId);
}
