import 'package:equatable/equatable.dart';

class SharedSnooze extends Equatable {
  const SharedSnooze({
    required this.remindAt,
    required this.minutes,
    this.byAccountId,
    this.byName,
    this.byAvatarCode,
  });

  final DateTime remindAt;
  final int minutes;

  final String? byAccountId;
  final String? byName;
  final String? byAvatarCode;

  bool waitsAt(DateTime now) => remindAt.isAfter(now.toUtc());

  @override
  List<Object?> get props => [
    remindAt,
    minutes,
    byAccountId,
    byName,
    byAvatarCode,
  ];
}
