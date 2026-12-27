import 'dart:ui' show Size;

// Regression tests for the example app. They run on the host (`flutter test`
// from this directory), so the example is verifiable without an emulator.
import 'package:flutter/material.dart' as sdk_material;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as material_ui;
import 'package:zuraffa_markdown_example/main.dart' as app;
import 'package:zuraffa_markdown_example/material_ui_demo.dart'
    as material_demo;
import 'package:zuraffa_markdown_example/screens/demo_card.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

void main() {
  testWidgets(
    'the example app is built on material_ui, not the SDK Material library',
    (tester) async {
      app.main();
      await tester.pumpAndSettle();

      expect(find.byType(material_ui.MaterialApp), findsOneWidget);
      expect(find.byType(sdk_material.MaterialApp), findsNothing);
    },
  );

  testWidgets(
    'the material_ui demo renders Markdown with no SDK Theme ancestor',
    (tester) async {
      material_demo.main();
      await tester.pumpAndSettle();

      expect(find.byType(Markdown), findsOneWidget);
      expect(find.byType(sdk_material.Theme), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('every demo opens and every tab renders', (tester) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    app.main();
    await tester.pumpAndSettle();

    final cards = tester.widgetList<DemoCard>(find.byType(DemoCard)).toList();
    expect(cards, isNotEmpty);

    for (var i = 0; i < cards.length; i++) {
      final title = cards[i].widget.title;
      await tester.ensureVisible(find.byType(DemoCard).at(i));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DemoCard).at(i));
      await tester.pumpAndSettle();

      for (final tab in <String>['Formatted', 'Raw', 'Notes']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'demo "$title" threw on the $tab tab',
        );
      }

      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
