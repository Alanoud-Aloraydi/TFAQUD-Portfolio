import 'package:app/core/utils/time_zones.dart';
import 'package:equatable/equatable.dart';

enum Prayer { fajr, dhuhr, asr, maghrib, isha }

class PrayerDay extends Equatable {
  PrayerDay({
    required this.date,
    required this.city,
    required Map<Prayer, String> times,
    this.timeZone = defaultPatientZone,
  }) : times = Map.unmodifiable(times);

  final DateTime date;
  final String city;

  final Map<Prayer, String> times;

  final String timeZone;

  @override
  List<Object?> get props => [date, city, times, timeZone];
}
