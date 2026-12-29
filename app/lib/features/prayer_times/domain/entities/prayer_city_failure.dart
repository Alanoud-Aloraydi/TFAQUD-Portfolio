import 'package:app/core/errors/failure.dart';

/// The patient's city was typed by hand so its place is not known
class PrayerCityUnknownFailure extends Failure {
  const PrayerCityUnknownFailure() : super('prayer_times.city_unknown');
}
