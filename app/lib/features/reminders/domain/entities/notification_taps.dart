const String snoozeAction = 'snooze';

const Duration notificationSnooze = Duration(minutes: 15);

const String snoozeTapPrefix = 'snooze-action:';

bool isSnoozeTap(String tap) => tap.startsWith(snoozeTapPrefix);

const String pushTapPrefix = 'push:';
const String pushItemSeparator = '#';

const String serverReminderTapPrefix = 'server-reminder:';

String pushTap(String text) => text.startsWith(serverReminderTapPrefix)
    ? text.substring(serverReminderTapPrefix.length)
    : '$pushTapPrefix$text';

String? pushKind(String tap) => tap.startsWith(pushTapPrefix)
    ? tap.substring(pushTapPrefix.length).split(pushItemSeparator).first
    : null;

String? pushTapItem(String tap) {
  if (pushKind(tap) == null) return null;
  final int at = tap.indexOf(pushItemSeparator);
  return at < 0 ? null : tap.substring(at + 1);
}
