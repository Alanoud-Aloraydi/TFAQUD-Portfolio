import 'package:app/core/reminders/shared_snooze.dart';

abstract final class SharedSnoozeModel {
  static SharedSnooze? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final Object? remindAt = json['remind_at'];
    final Object? minutes = json['minutes'];
    if (remindAt is! String || minutes is! int) return null;
    final DateTime? at = DateTime.tryParse(remindAt);
    if (at == null) return null;
    final Object? by = json['snoozed_by'];
    return SharedSnooze(
      remindAt: at.toUtc(),
      minutes: minutes,
      byAccountId: by is Map<String, dynamic>
          ? by['account_id'] as String?
          : null,
      byName: by is Map<String, dynamic> ? by['name'] as String? : null,
      byAvatarCode: by is Map<String, dynamic>
          ? by['avatar_code'] as String?
          : null,
    );
  }
}
