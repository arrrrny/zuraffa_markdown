// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

void main() => defineTests();

void defineTests() {
  group('Compatible with SelectionArea when selectable is default to false', () {
    testWidgets('Text can be selected', (WidgetTester tester) async {
      SelectedContent? content;

      const String data = 'How are you?';
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            child: const Markdown(data: data),
            onSelectionChanged: (SelectedContent? selectedContent) => content = selectedContent,
          ),
        ),
      );

      final TestGesture gesture = await tester.startGesture(
        tester.getTopLeft(find.text('How are you?')),
        kind: PointerDeviceKind.mouse,
      );
      addTearDown(gesture.removePointer);
      await tester.pump();

      await gesture.moveTo(tester.getBottomRight(find.text('How are you?')));
      await gesture.up();
      await tester.pump();

      expect(content, isNotNull);
      expect(content!.plainText, 'How are you?');
    });

    testWidgets('List can be selected', (WidgetTester tester) async {
      SelectedContent? content;

      const String data = '- Item 1\n- Item 2\n- Item 3';
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            child: const Markdown(data: data),
            onSelectionChanged: (SelectedContent? selectedContent) => content = selectedContent,
          ),
        ),
      );

      final TestGesture gesture = await tester.startGesture(
        tester.getTopLeft(find.byType(Markdown)),
        kind: PointerDeviceKind.mouse,
      );
      addTearDown(gesture.removePointer);
      await tester.pump();

      await gesture.moveTo(tester.getBottomRight(find.byType(Markdown)));
      await gesture.up();
      await tester.pump();

      expect(content, isNotNull);
      expect(content!.plainText, '•Item 1•Item 2•Item 3');
    });
  });

  group('selectable Markdown inside SelectionArea participates in it', () {
    const String data = 'Alpha paragraph.\n\nBeta paragraph.';

    Future<SelectedContent?> pumpAndSelectAll(WidgetTester tester) async {
      SelectedContent? content;
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            onSelectionChanged: (SelectedContent? selectedContent) => content = selectedContent,
            child: const MarkdownBody(data: data, selectable: true),
          ),
        ),
      );
      await tester.pump();
      tester.state<SelectionAreaState>(find.byType(SelectionArea)).selectableRegion.selectAll();
      await tester.pump();
      return content;
    }

    testWidgets('select-all through the ancestor reports the Markdown text', (WidgetTester tester) async {
      final SelectedContent? content = await pumpAndSelectAll(tester);

      expect(content, isNotNull);
      expect(content!.plainText, contains('Alpha paragraph.'));
      expect(content.plainText, contains('Beta paragraph.'));
    });

    testWidgets('a drag reports through the ancestor SelectionArea', (WidgetTester tester) async {
      SelectedContent? content;
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            onSelectionChanged: (SelectedContent? selectedContent) => content = selectedContent,
            child: const MarkdownBody(data: data, selectable: true),
          ),
        ),
      );
      await tester.pump();

      final TestGesture gesture = await tester.startGesture(
        tester.getTopLeft(find.text('Alpha paragraph.')),
        kind: PointerDeviceKind.mouse,
      );
      addTearDown(gesture.removePointer);
      await tester.pump();
      await gesture.moveTo(tester.getBottomRight(find.text('Beta paragraph.')));
      await gesture.up();
      await tester.pump();

      expect(content, isNotNull);
      expect(content!.plainText, contains('Alpha paragraph.'));
      expect(content!.plainText, contains('Beta paragraph.'));
    });

    testWidgets('the Markdown onSelectionChanged is not called when the ancestor owns the surface', (
      WidgetTester tester,
    ) async {
      int ownCalls = 0;
      SelectedContent? content;
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            onSelectionChanged: (SelectedContent? selectedContent) => content = selectedContent,
            child: MarkdownBody(
              data: data,
              selectable: true,
              onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) => ownCalls++,
            ),
          ),
        ),
      );
      await tester.pump();
      tester.state<SelectionAreaState>(find.byType(SelectionArea)).selectableRegion.selectAll();
      await tester.pump();

      expect(content, isNotNull);
      expect(ownCalls, 0);
    });

    testWidgets('a custom contextMenuBuilder does not opt out of the ancestor surface', (WidgetTester tester) async {
      SelectedContent? content;
      Widget customContextMenuBuilder(BuildContext context, EditableTextState editableTextState) {
        return const SizedBox.shrink();
      }

      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            onSelectionChanged: (SelectedContent? selectedContent) => content = selectedContent,
            child: MarkdownBody(data: data, selectable: true, contextMenuBuilder: customContextMenuBuilder),
          ),
        ),
      );
      await tester.pump();

      // The ancestor surface owns the toolbar: no per-block SelectableText.
      expect(find.byType(SelectableText), findsNothing);
      tester.state<SelectionAreaState>(find.byType(SelectionArea)).selectableRegion.selectAll();
      await tester.pump();
      expect(content, isNotNull);
    });

    testWidgets('an inert SelectionContainer does not disable the Markdown surface', (WidgetTester tester) async {
      final List<String> reported = <String>[];
      final NewlineJoiningSelectionDelegate delegate = NewlineJoiningSelectionDelegate();
      addTearDown(delegate.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionContainer(
            delegate: delegate,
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

      // A container without a SelectableRegion above it cannot drive pointer
      // selection, so the Markdown must keep its own region.
      expect(find.byType(SelectableRegion), findsOneWidget);
      tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll();
      await tester.pump();

      expect(reported, isNotEmpty);
      expect(reported, anyElement(contains('Alpha paragraph.')));
    });
  });

  group('Multi-block copy under SelectionArea', () {
    testWidgets('select-all joins blocks with separators', (WidgetTester tester) async {
      SelectedContent? content;

      const String data =
          '# Title\n\nFirst paragraph alpha.\n\nSecond **bold** paragraph bravo.\n\n- item one\n- item two\n\n> A quoted line.\n\nThird paragraph charlie.';
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            onSelectionChanged: (SelectedContent? selectedContent) => content = selectedContent,
            child: const MarkdownBody(data: data, joinSelectedBlocks: true),
          ),
        ),
      );

      await tester.pump();
      tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll();
      await tester.pump();

      expect(content, isNotNull);
      expect(
        content!.plainText,
        'Title\n\nFirst paragraph alpha.\n\nSecond bold paragraph bravo.\n\n• item one\n\n• item two\n\nA quoted line.\n\nThird paragraph charlie.',
      );
    });
  });

  group('NewlineJoiningSelectionDelegate joins same-line selectables', () {
    Future<SelectedContent?> selectAllRow(
      WidgetTester tester, {
      TextDirection textDirection = TextDirection.ltr,
    }) async {
      SelectedContent? content;
      final NewlineJoiningSelectionDelegate delegate = NewlineJoiningSelectionDelegate();
      addTearDown(delegate.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            onSelectionChanged: (SelectedContent? selectedContent) => content = selectedContent,
            child: Directionality(
              textDirection: textDirection,
              child: SelectionContainer(
                delegate: delegate,
                child: const Row(mainAxisSize: MainAxisSize.min, children: <Widget>[Text('alpha'), Text('beta')]),
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll();
      await tester.pump();
      return content;
    }

    testWidgets('side-by-side selectables are joined with a single space', (WidgetTester tester) async {
      final SelectedContent? content = await selectAllRow(tester);

      expect(content, isNotNull);
      expect(content!.plainText, 'alpha beta');
    });

    testWidgets('RTL side-by-side selectables are joined with a single space', (WidgetTester tester) async {
      final SelectedContent? content = await selectAllRow(tester, textDirection: TextDirection.rtl);

      expect(content, isNotNull);
      // The selectables are ordered left-to-right by the registrar, so the
      // RTL row copies in visual order; the join between them is one space.
      expect(content!.plainText, 'beta alpha');
    });
  });
}
