import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:equatable/equatable.dart';

enum PrayerTimesStatus { loading, ready, cityUnknown, failure }

class PrayerTimesState extends Equatable {
  const PrayerTimesState({
    this.status = PrayerTimesStatus.loading,
    this.day,
    this.messageKey,
  });

  final PrayerTimesStatus status;
  final PrayerDay? day;
  final String? messageKey;

  @override
  List<Object?> get props => [status, day, messageKey];
}
