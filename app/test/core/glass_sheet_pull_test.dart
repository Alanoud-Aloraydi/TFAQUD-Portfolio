import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/widget_harness.dart';

void main() {
  group('a glass sheet taller than the screen', () {
    setUpAll(initTestLocalization);

    // Taller than the screen so its content scrolls
    Future<void> open(WidgetTester tester) async {
      await pumpArabic(
        tester,
        home: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showGlassSheet<void>(
                context,
                title: 'Sheet',
                builder: (_) => Column(
                  children: <Widget>[
                    for (int i = 0; i < 40; i++)
                      SizedBox(height: 60, child: Text('row $i')),
                  ],
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Sheet'), findsOneWidget);
    }

    testWidgets('closes when pulled down far from its content', (tester) async {
      await open(tester);

      await tester.timedDrag(
        find.text('row 3'),
        const Offset(0, 300),
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sheet'), findsNothing);
    });

    testWidgets('goes back when pulled down a little', (tester) async {
      await open(tester);
      final Offset before = tester.getTopLeft(find.text('Sheet'));

      await tester.timedDrag(
        find.text('row 3'),
        const Offset(0, 60),
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sheet'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Sheet')), before);
    });

    testWidgets('scrolls its content, not the sheet, away from the top', (
      tester,
    ) async {
      await open(tester);

      await tester.timedDrag(
        find.text('row 5'),
        const Offset(0, -300),
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();
      await tester.timedDrag(
        find.text('row 8'),
        const Offset(0, 200),
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sheet'), findsOneWidget);
    });

    testWidgets('stays while a list inside it scrolls back up', (tester) async {
      final ScrollController list = ScrollController(initialScrollOffset: 600);
      addTearDown(list.dispose);
      await pumpArabic(
        tester,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showGlassSheet<void>(
              context,
              title: 'Sheet',
              builder: (_) => Column(
                children: <Widget>[
                  SizedBox(
                    height: 400,
                    child: ListView.builder(
                      controller: list,
                      itemExtent: 60,
                      itemBuilder: (_, i) => Text('item $i'),
                    ),
                  ),
                  const SizedBox(height: 900),
                ],
              ),
            ),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.timedDrag(
        find.text('item 12'),
        const Offset(0, 300),
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sheet'), findsOneWidget);
      expect(list.offset, lessThan(600));
    });
  });
}
