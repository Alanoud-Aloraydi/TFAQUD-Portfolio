import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';

const String snoozePart = 'snooze';

/// An older key is replaced since v2 events repeated with no end
const String _keyVersion = 'v3';

final RegExp _versioned = RegExp(r'^v\d+$');

String selectionKey(String circleId, CalendarSyncCategory category) =>
    '$circleId:${category.name}';

String eventKey(String circleId, CalendarSyncCategory category, String rest) =>
    '$_keyVersion:${selectionKey(circleId, category)}:$rest';

/// The selection an event belongs to
String? groupOf(String key) {
  final List<String> parts = key.split(':');
  return parts.length > 3 && parts.first == _keyVersion
      ? '${parts[1]}:${parts[2]}'
      : null;
}

bool repeatsByKey(String key) {
  final List<String> parts = key.split(':');
  return _versioned.hasMatch(parts.first)
      ? parts.length > 3 &&
            parts[2] != CalendarSyncCategory.appointments.name &&
            parts[3] != snoozePart
      : !key.startsWith('appointment:');
}
