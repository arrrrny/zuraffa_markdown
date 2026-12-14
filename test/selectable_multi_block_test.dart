// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  const String data = 'First paragraph alpha.\n\nSecond paragraph bravo.';

  // The caret origin sits on the line's top edge; nudge into the glyphs so the
  // pointer is inside the text's hit-test area.
  Offset insideParagraph(WidgetTester tester, String text, int offset) =>
      positionInRenderedParagraph(tester, text, offset) + const Offset(0, 5);

  testWidgets('selectable markdown is one selection surface', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Material(child: MarkdownBody(data: data, selectable: true)),
      ),
    );

    expect(find.byType(SelectableRegion), findsOneWidget);
    // The legacy per-block implementation would register one SelectableText per
    // block; the shared surface renders plain text instead.
    expect(find.byType(SelectableText), findsNothing);
  });

  testWidgets('a drag selects text across block boundaries', (WidgetTester tester) async {
    final List<String> reported = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: MarkdownBody(
            data: data,
            selectable: true,
            onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {
              if (text != null) {
                reported.add(text);
              }
            },
          ),
        ),
      ),
    );

    final Offset start = insideParagraph(tester, 'First paragraph alpha.', 4);
    final Offset end = insideParagraph(tester, 'Second paragraph bravo.', 8);
    final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await tester.pump();
    for (int step = 1; step <= 8; step++) {
      await gesture.moveTo(Offset.lerp(start, end, step / 8)!);
      await tester.pump();
    }
    await gesture.up();
    await tester.pump();

    // Both ends of the drag were part of the same selection.
    expect(reported.any((String text) => text.startsWith('First paragraph')), isTrue);
    expect(reported.any((String text) => text.startsWith('Second paragraph')), isTrue);
  });

  testWidgets('selecting all reports every block', (WidgetTester tester) async {
    final List<String> reported = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: MarkdownBody(
            data: data,
            selectable: true,
            onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {
              if (text != null) {
                reported.add(text);
              }
            },
          ),
        ),
      ),
    );

    await tester.pump();
    tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll();
    await tester.pump();

    expect(reported, contains('First paragraph alpha.'));
    expect(reported, contains('Second paragraph bravo.'));
  });

  testWidgets('a scrolling Markdown reports selections readable by textInside', (WidgetTester tester) async {
    final List<(String, TextSelection)> reported = <(String, TextSelection)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: SizedBox(
            height: 200,
            child: Markdown(
              data: data,
              selectable: true,
              onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {
                if (text != null) {
                  reported.add((text, selection));
                }
              },
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll();
    await tester.pump();

    expect(reported, isNotEmpty);
    for (final (String text, TextSelection selection) in reported) {
      expect(selection.textInside(text), isNotNull);
    }
  });
}
