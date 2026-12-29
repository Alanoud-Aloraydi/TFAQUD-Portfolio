import 'package:app/core/utils/app_settings_page.dart';

import 'dart:async';

import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

// iOS asks only once so a refused switch opens Settings
Future<void> leaveForSettings(
  BuildContext context,
  String wordsKey, {
  required String failedKey,
}) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final String failed = context.tr(failedKey);
  final Completer<void> shown = Completer<void>();
  AppToast.showText(
    messenger,
    context.tr(wordsKey),
    onVisible: () {
      if (!shown.isCompleted) shown.complete();
    },
  );
  // A word that never shows does not keep the app here
  await shown.future.timeout(AppMotion.settingsLead, onTimeout: () {});
  await Future<void>.delayed(AppMotion.settingsLead);
  if (!await openAppSettingsPage()) {
    AppToast.showText(messenger, failed, kind: ToastKind.error);
  }
}
