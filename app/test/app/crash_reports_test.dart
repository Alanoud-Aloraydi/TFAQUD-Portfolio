import 'package:app/app/services/crash_reports.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  test('a crash report keeps the error type and drops what the user wrote', () {
    final SentryEvent event = SentryEvent(
      exceptions: <SentryException>[
        SentryException(type: 'FormatException', value: 'Metformin for Nora'),
      ],
      message: SentryMessage('Nora'),
      breadcrumbs: <Breadcrumb>[Breadcrumb(message: 'opened Nora')],
      user: SentryUser(id: 'install'),
      request: SentryRequest(url: 'https://api.test/circles/1'),
    );
    event.contexts['flutter_error_details'] = <String, String>{'w': 'Nora'};

    final Map<String, dynamic> sent = CrashReports.withoutUserData(event)
        .toJson();

    expect(sent.toString(), contains('FormatException'));
    for (final String word in <String>['Nora', 'Metformin', 'install', 'api']) {
      expect(sent.toString(), isNot(contains(word)));
    }
  });

  test('every report goes through that and none carries a trail', () {
    final SentryFlutterOptions options = SentryFlutterOptions();

    CrashReports.configure(options);

    expect(options.beforeSend, isNotNull);
    expect(options.maxBreadcrumbs, 0);
    expect(options.attachScreenshot, isFalse);
    expect(options.sendDefaultPii, isFalse);
  });

  test('without a Sentry address the app just starts', () async {
    dotenv.loadFromString(envString: 'SENTRY_DSN=');
    addTearDown(dotenv.clean);
    bool started = false;

    await CrashReports.run(() => started = true);

    expect(started, isTrue);
  });
}
