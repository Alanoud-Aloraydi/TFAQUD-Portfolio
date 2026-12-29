import 'package:app/features/reminders/domain/entities/app_permission.dart';

bool notificationsNeedSettings(AppPermission allowed) =>
    !allowed.usable && allowed != AppPermission.notAsked;
