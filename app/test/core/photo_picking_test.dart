import 'dart:async';

import 'package:app/core/media/photo_picking.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/widget_harness.dart';

const MethodChannel _picker = MethodChannel('plugins.flutter.io/image_picker');

void main() {
  late List<String> calls;
  Map<String, Object>? lost;

  setUpAll(initTestLocalization);

  setUp(() {
    calls = <String>[];
    lost = null;
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_picker, (MethodCall call) async {
      calls.add(call.method);
      return call.method == 'retrieve' ? lost : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_picker, null));
  });

  Future<void> open(WidgetTester tester) async {
    await pumpArabic(
      tester,
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => unawaited(
              choosePhoto(context, title: 'photo', canRemove: false),
            ),
            child: const Text('photo of the medicine'),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
  }

  Finder recovered() => find.text('photos.recovered'.tr());

  testWidgets('a photo Android lost while the camera was open is offered', (
    WidgetTester tester,
  ) async {
    lost = <String, Object>{'type': 'image', 'path': 'lost.jpg'};

    await open(tester);

    expect(recovered(), findsOneWidget);
    expect(find.text('photos.camera'.tr()), findsOneWidget);
  });

  testWidgets('with nothing lost the sheet has only the usual choices', (
    WidgetTester tester,
  ) async {
    await open(tester);

    expect(calls, <String>['retrieve']);
    expect(recovered(), findsNothing);
    expect(find.text('photos.library'.tr()), findsOneWidget);
  });

  testWidgets('an iPhone never loses the photo and is not asked', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await open(tester);
    debugDefaultTargetPlatformOverride = null;

    expect(calls, isEmpty);
    expect(find.text('photos.camera'.tr()), findsOneWidget);
  });
}
