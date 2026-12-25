// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' as sdk_material;
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('contextMenuBuilder', () {
    testWidgets('uses the default context menu builder when omitted', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: MarkdownBody(data: 'Selectable text', selectable: true)));

      final SelectableRegion region = tester.widget<SelectableRegion>(find.byType(SelectableRegion));

      expect(region.contextMenuBuilder, isNotNull);
    });

    testWidgets('can suppress the selectable text context menu', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: MarkdownBody(data: 'Selectable text', selectable: true, contextMenuBuilder: null)),
      );

      final SelectableRegion region = tester.widget<SelectableRegion>(find.byType(SelectableRegion));
      final SelectableRegionState state = tester.state<SelectableRegionState>(find.byType(SelectableRegion));
      final BuildContext context = tester.element(find.byType(SelectableRegion));

      // SelectableRegion force-unwraps its builder when the toolbar is shown,
      // so suppression is an empty widget rather than a null builder.
      expect(region.contextMenuBuilder, isNotNull);
      expect(region.contextMenuBuilder!(context, state), isA<SizedBox>());
    });

    testWidgets('passes a custom context menu builder to selectable text', (WidgetTester tester) async {
      Widget customContextMenuBuilder(BuildContext context, EditableTextState editableTextState) {
        return const SizedBox.shrink();
      }

      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(data: 'Selectable text', selectable: true, contextMenuBuilder: customContextMenuBuilder),
        ),
      );

      // A custom editable-text toolbar keeps the per-block SelectableText
      // implementation, since a SelectableRegion cannot host it.
      final SelectableText text = tester.widget<SelectableText>(find.byType(SelectableText));

      expect(text.contextMenuBuilder, same(customContextMenuBuilder));
    });

    testWidgets('the default editable context menu builder picks the SDK toolbar under an SDK Theme', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        sdk_material.Theme(
          data: sdk_material.ThemeData(),
          child: boilerplate(const MarkdownBody(data: 'Selectable text', selectable: true)),
        ),
      );

      expect(find.byType(SelectableText), findsOneWidget);
      final SelectableText text = tester.widget<SelectableText>(find.byType(SelectableText));
      final BuildContext context = tester.element(find.byType(SelectableText));
      final EditableTextState state = tester.state<EditableTextState>(find.byType(EditableText));

      final Widget toolbar = text.contextMenuBuilder!(context, state);
      expect(toolbar, isA<sdk_material.AdaptiveTextSelectionToolbar>());
    });

    testWidgets('the default editable context menu builder keeps material_ui without an SDK Theme', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        Theme(
          data: ThemeData.light(),
          child: boilerplate(const MarkdownBody(data: 'Selectable text', selectable: true)),
        ),
      );

      expect(find.byType(SelectableText), findsOneWidget);
      final SelectableText text = tester.widget<SelectableText>(find.byType(SelectableText));
      final BuildContext context = tester.element(find.byType(SelectableText));
      final EditableTextState state = tester.state<EditableTextState>(find.byType(EditableText));

      final Widget toolbar = text.contextMenuBuilder!(context, state);
      expect(toolbar, isA<AdaptiveTextSelectionToolbar>());
      expect(toolbar, isNot(isA<sdk_material.AdaptiveTextSelectionToolbar>()));
    });

    testWidgets('selection callback receives rich text as plain text', (WidgetTester tester) async {
      String? selectedText;

      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(
            data: 'Selectable **rich** text',
            selectable: true,
            onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {
              selectedText = text;
            },
          ),
        ),
      );

      await tester.pump();
      tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll();
      await tester.pump();

      expect(selectedText, 'Selectable rich text');
    });
  });

  // These tests pin down the behaviour change introduced with contextMenuBuilder:
  // onSelectionChanged reports the full block text as plain text, not the
  // top-level `TextSpan.text`. For any paragraph containing more than one inline
  // span (bold, italic, code, links, ...) the parent span is built as
  // `TextSpan(children: [...])` with a null `.text`, so callers need the full
  // plain text to drive their selection UIs.
  group('onSelectionChanged plain text', () {
    Future<String?> selectAll(WidgetTester tester, String data) async {
      String? reported;
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: MarkdownBody(
              data: data,
              selectable: true,
              onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {
                reported = text;
              },
            ),
          ),
        ),
      );

      await tester.pump();
      tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll();
      await tester.pump();
      return reported;
    }

    testWidgets('plain-only paragraph is reported unchanged', (WidgetTester tester) async {
      expect(await selectAll(tester, 'Just some plain text'), 'Just some plain text');
    });

    testWidgets('multiple mixed inline styles are fully concatenated', (WidgetTester tester) async {
      // Regression guard: the parent span has no top-level text (it is built
      // from children), so a `text.text`-only path would report null.
      expect(await selectAll(tester, '**bold** _italic_ and `code`'), 'bold italic and code');
    });

    testWidgets('link text is included in the reported plain text', (WidgetTester tester) async {
      expect(await selectAll(tester, 'Visit [our site](https://example.com) now'), 'Visit our site now');
    });

    testWidgets('reported plain text is usable with TextSelection.textInside', (WidgetTester tester) async {
      String? reported;
      TextSelection? reportedSelection;
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: MarkdownBody(
              data: 'alpha **beta** gamma',
              selectable: true,
              onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {
                reported = text;
                reportedSelection = selection;
              },
            ),
          ),
        ),
      );

      // Select "beta" within "alpha beta gamma".
      final Offset start = positionInRenderedParagraph(tester, 'alpha beta gamma', 6);
      final Offset end = positionInRenderedParagraph(tester, 'alpha beta gamma', 10);
      final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await tester.pump();
      await gesture.moveTo(end);
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(reported, 'alpha beta gamma');
      expect(reportedSelection!.textInside(reported!), 'beta');
    });
  });

  group('selection toolbar across Material families', () {
    Future<void> selectSomeText(WidgetTester tester, String plainText) async {
      final Offset start = positionInRenderedParagraph(tester, plainText, 0);
      final Offset end = positionInRenderedParagraph(tester, plainText, plainText.length ~/ 2);
      final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await tester.pump();
      await gesture.moveTo(Offset.lerp(start, end, 0.5)!);
      await tester.pump();
      await gesture.moveTo(end);
      await tester.pump();
      await gesture.up();
      await tester.pump();
    }

    testWidgets('an SDK MaterialApp builds the SDK toolbar, not material_ui', (WidgetTester tester) async {
      // Regression guard: the default context menu builder used to always build
      // material_ui's AdaptiveTextSelectionToolbar, which asserts on a missing
      // material_ui MaterialLocalizations inside an SDK MaterialApp. The
      // integration test "surfaces the selection toolbar on long press" failed
      // on-device with exactly that assertion.
      await tester.pumpWidget(sdk_material.MaterialApp(home: MarkdownBody(data: 'Selectable text', selectable: true)));

      await selectSomeText(tester, 'Selectable text');
      final SelectableRegion region = tester.widget<SelectableRegion>(find.byType(SelectableRegion));
      final BuildContext context = tester.element(find.byType(SelectableRegion));
      final SelectableRegionState state = tester.state<SelectableRegionState>(find.byType(SelectableRegion));

      final Widget toolbar = region.contextMenuBuilder!(context, state);

      expect(toolbar, isA<sdk_material.AdaptiveTextSelectionToolbar>());
    });

    testWidgets('a material_ui MaterialApp still builds the material_ui toolbar', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(home: MarkdownBody(data: 'Selectable text', selectable: true)));

      await selectSomeText(tester, 'Selectable text');
      final SelectableRegion region = tester.widget<SelectableRegion>(find.byType(SelectableRegion));
      final BuildContext context = tester.element(find.byType(SelectableRegion));
      final SelectableRegionState state = tester.state<SelectableRegionState>(find.byType(SelectableRegion));

      final Widget toolbar = region.contextMenuBuilder!(context, state);

      expect(toolbar, isA<AdaptiveTextSelectionToolbar>());
      expect(toolbar, isNot(isA<sdk_material.AdaptiveTextSelectionToolbar>()));
    });
  });
}
