import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Sends a crash's type and stack to Sentry and never what the user wrote
abstract final class CrashReports {
  static Future<void> run(FutureOr<void> Function() startApp) async {
    final String dsn = dotenv.env['SENTRY_DSN'] ?? '';
    if (kDebugMode || dsn.isEmpty) return startApp();
    await SentryFlutter.init((SentryFlutterOptions options) {
      options.dsn = dsn;
      configure(options);
    }, appRunner: startApp);
  }

  @visibleForTesting
  static void configure(SentryFlutterOptions options) {
    options
      ..sendDefaultPii = false
      ..maxBreadcrumbs = 0
      ..enablePrintBreadcrumbs = false
      ..enableAutoNativeBreadcrumbs = false
      ..enableUserInteractionBreadcrumbs = false
      ..enableUserInteractionTracing = false
      ..enableAutoPerformanceTracing = false
      ..beforeSend = (SentryEvent event, Hint hint) => withoutUserData(event);
  }

  /// An error's text can quote a medicine or a name so only its type stays
  @visibleForTesting
  static SentryEvent withoutUserData(SentryEvent event) {
    for (final SentryException exception
        in event.exceptions ?? const <SentryException>[]) {
      exception.value = null;
    }
    event
      ..message = null
      ..breadcrumbs = null
      ..request = null
      ..user = null
      ..serverName = null
      ..transaction = null;
    event.contexts.remove('flutter_error_details');
    return event;
  }
}
