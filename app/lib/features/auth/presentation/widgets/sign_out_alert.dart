import 'package:app/core/widgets/overlays/app_alert.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

Future<bool?> askSignOutConfirmation(BuildContext context) {
  return showAppAlert<bool>(
    context,
    title: context.tr('auth.sign_out_title'),
    message: context.tr('auth.sign_out_message'),
    actions: <AppAlertAction<bool>>[
      AppAlertAction<bool>(label: context.tr('common.cancel'), value: false),
      AppAlertAction<bool>(
        label: context.tr('auth.sign_out'),
        value: true,
        destructive: true,
      ),
    ],
  );
}
