// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  // The plain Text block carrying exactly [plainText], skipping the decorative
  // bullets and checkboxes the builder also renders as Text widgets.
  Text textBlock(WidgetTester tester, String plainText) {
    return tester
        .widgetList<Text>(find.byType(Text))
        .firstWhere(
          (Text text) => text.textSpan?.toPlainText() == plainText,
          orElse: () => throw StateError('No Text block rendered with "$plainText".'),
        );
  }

  group('maxLines and overflow', () {
    testWidgets('Given a MarkdownBody without maxLines or overflow '
        'Then each text block keeps the inherited defaults', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'Hello')));

      final Text text = textBlock(tester, 'Hello');
      expect(text.maxLines, isNull);
      expect(text.overflow, isNull);
    });

    testWidgets('Given a MarkdownBody with maxLines and overflow '
        'Then every text block carries them', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(const MarkdownBody(data: 'first\n\nsecond', maxLines: 2, overflow: TextOverflow.ellipsis)),
      );

      for (final String plainText in <String>['first', 'second']) {
        final Text text = textBlock(tester, plainText);
        expect(text.maxLines, 2, reason: 'maxLines on "$plainText"');
        expect(text.overflow, TextOverflow.ellipsis, reason: 'overflow on "$plainText"');
      }
    });

    testWidgets('Given a Markdown with maxLines and overflow '
        'Then its text blocks carry them', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Markdown(data: 'Hello', maxLines: 1, overflow: TextOverflow.fade)));

      final Text text = textBlock(tester, 'Hello');
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.fade);
    });

    testWidgets('Given a selectable MarkdownBody rendered per block '
        'Then each SelectableText carries maxLines', (WidgetTester tester) async {
      // A bare tree has no Overlay, so selection keeps the legacy per-block
      // SelectableText implementation.
      await tester.pumpWidget(
        boilerplate(const MarkdownBody(data: 'Hello', selectable: true, maxLines: 1, overflow: TextOverflow.ellipsis)),
      );

      final SelectableText text = tester.widget<SelectableText>(find.byType(SelectableText));
      expect(text.maxLines, 1);
      // SelectableText exposes no overflow property, so the widget's overflow
      // has no channel on this path and cannot be asserted; passing it here
      // pins that it is accepted without error.
    });

    testWidgets('Given a selectable MarkdownBody on the shared selection surface '
        'Then its text blocks carry maxLines and overflow', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Material(
            child: MarkdownBody(data: 'Hello', selectable: true, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      );

      expect(find.byType(SelectableRegion), findsOneWidget);
      final Text text = textBlock(tester, 'Hello');
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
    });

    testWidgets('Given a MarkdownBody whose maxLines changes '
        'Then the rendered text updates without a data change', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'Hello', maxLines: 1)));
      expect(textBlock(tester, 'Hello').maxLines, 1);

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'Hello', maxLines: 3)));
      expect(textBlock(tester, 'Hello').maxLines, 3);
    });

    testWidgets('Given a multi-line paragraph with maxLines 1 '
        'Then the block is laid out one line tall instead of all three', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'a\nb\nc')));
      final double fullHeight = tester.getSize(find.byType(RichText).first).height;

      await tester.pumpWidget(
        boilerplate(const MarkdownBody(data: 'a\nb\nc', maxLines: 1, overflow: TextOverflow.ellipsis)),
      );
      final double clippedHeight = tester.getSize(find.byType(RichText).first).height;

      expect(clippedHeight, lessThan(fullHeight));
    });
  });
}
