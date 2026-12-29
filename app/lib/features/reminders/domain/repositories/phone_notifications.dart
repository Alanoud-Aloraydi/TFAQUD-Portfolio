import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:equatable/equatable.dart';

abstract interface class PhoneNotifications {
  Future<void> initialize();

  Future<bool> requestPermission();

  Future<AppPermission> permission();

  // False when Android may hold a reminder back to save the battery
  Future<bool> comesOnTime();

  // Opens the page where Android lets the app remind at the exact minute
  Future<void> allowOnTime();

  Future<Map<int, String>> pending();

  Future<void> schedule(ScheduledNotification notification);

  Future<void> cancel(int id);

  Future<void> cancelAll();

  Stream<String> get taps;

  String? takeLaunchTap();
}

class ScheduledNotification extends Equatable {
  const ScheduledNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
    this.thread,
    this.snoozable = false,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;
  final String payload;
  final String? thread;

  final bool snoozable;

  @override
  List<Object?> get props => [id, at, title, body, payload, thread, snoozable];
}
