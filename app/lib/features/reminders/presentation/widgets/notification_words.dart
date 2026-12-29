import 'package:app/features/reminders/domain/entities/app_permission.dart';

String notificationValueKey(AppPermission allowed) => switch (allowed) {
  AppPermission.granted => 'account.notifications_on',
  AppPermission.partial => 'account.notifications_partial',
  // Neither platform tells a refusal from a question not yet asked
  AppPermission.notAsked => 'account.notifications_not_asked',
  AppPermission.denied => 'account.notifications_off',
};

String notificationStateKey(AppPermission allowed, {required bool wanted}) =>
    allowed.usable && !wanted
    ? 'account.notifications_paused'
    : notificationValueKey(allowed);

// Why the reminders cannot arrive properly or null when they can
String? notificationProblemKey(AppPermission allowed) => switch (allowed) {
  AppPermission.denied => 'circle_overview.notifications_denied',
  AppPermission.partial => 'account.notifications_quiet',
  _ => null,
};
