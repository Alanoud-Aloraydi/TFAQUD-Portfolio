import 'package:app/features/reminders/domain/entities/item_keys.dart';
import 'package:app/features/reminders/domain/entities/notification_taps.dart';

String? pushTapText(Map<String, dynamic>? data, {String? action}) {
  if (_text(data, 'reminder') case final String payload) {
    final String snooze = action == snoozeAction ? snoozeTapPrefix : '';
    return '$serverReminderTapPrefix$snooze$payload';
  }
  final String? kind = _text(data, 'kind');
  if (kind == null) return null;
  final String? item = pushItemKey(data!);
  return item == null ? kind : '$kind$pushItemSeparator$item';
}

String? pushItemKey(Map<String, dynamic> data) {
  if (_text(data, 'invitation_id') case final String id) {
    return inboxItemKey(id);
  }
  if (_text(data, 'request_id') case final String id) {
    return switch (data['kind']) {
      'request_answer' || 'request_superseded' => answeredItemKey(id),
      _ => inboxItemKey(id),
    };
  }
  final String? circle = _text(data, 'circle_id');
  if (circle == null) return null;
  final String? day = _day(_text(data, 'scheduled_on'));
  if ((_text(data, 'schedule_id'), day) case (final String id, final d?)) {
    return '$circle|$id|$d';
  }
  if ((_text(data, 'plan_version_id'), _text(data, 'time_of_day'), day) case (
    final String version,
    final String time,
    final String d,
  )) {
    return '$circle|measurement|$version|$time|$d';
  }
  if (_text(data, 'appointment_id') case final String id) {
    return appointmentItemKey(circle, id);
  }
  return circle;
}

String? _text(Map<String, dynamic>? data, String name) => switch (data?[name]) {
  final String value when value.isNotEmpty => value,
  _ => null,
};

String? _day(String? iso) {
  final List<int?> parts = (iso ?? '').split('-').map(int.tryParse).toList();
  if (parts.length != 3 || parts.contains(null)) return null;
  return parts.join('-');
}
