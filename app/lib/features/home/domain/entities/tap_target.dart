import 'package:app/features/push/domain/entities/push_target.dart';
import 'package:app/features/reminders/domain/entities/item_keys.dart';
import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/domain/entities/reminder_payload_parts.dart';
import 'package:app/features/reminders/domain/entities/tapped_item.dart';

/// Where a tapped notification leads
typedef TapTarget = ({bool bell, String? circleId, String? item});

TapTarget tapTarget(String payload) {
  final String? item = tappedItemKey(payload);
  return (
    bell: opensBell(pushKind(payload), item),
    circleId: reminderCircleId(payload) ?? itemCircleId(item),
    item: item,
  );
}
