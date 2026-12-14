// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  List<double> spacerHeights(WidgetTester tester) => tester
      .widgetList<SizedBox>(find.descendant(of: find.byType(Column), matching: find.byType(SizedBox)))
      .map((SizedBox box) => box.height)
      .whereType<double>()
      .toList();

  group('blockSpacingByTag', () {
    testWidgets('a heading can have more spacing than a paragraph', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '# Heading\n\nParagraph',
            styleSheet: MarkdownStyleSheet(blockSpacing: 4, blockSpacingByTag: <String, double>{'h1': 20}),
          ),
        ),
      );

      final List<double> heights = spacerHeights(tester);
      expect(heights, contains(20));
      expect(heights, isNot(contains(4)));
    });

    testWidgets('an unlisted tag falls back to blockSpacing', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'First paragraph\n\nSecond paragraph',
            styleSheet: MarkdownStyleSheet(blockSpacing: 4, blockSpacingByTag: <String, double>{'h1': 20}),
          ),
        ),
      );

      final List<double> heights = spacerHeights(tester);
      expect(heights, contains(4));
      expect(heights, isNot(contains(20)));
    });

    testWidgets('the larger of two adjacent tags wins', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'Paragraph\n\n# Heading',
            styleSheet: MarkdownStyleSheet(blockSpacing: 4, blockSpacingByTag: <String, double>{'p': 12, 'h1': 20}),
          ),
        ),
      );

      final List<double> heights = spacerHeights(tester);
      expect(heights, contains(20));
      expect(heights, isNot(contains(12)));
    });

    testWidgets('a list item entry overrides listSpacing', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- Item 1\n- Item 2',
            styleSheet: MarkdownStyleSheet(
              blockSpacing: 8,
              listSpacing: 20,
              blockSpacingByTag: <String, double>{'li': 12},
            ),
          ),
        ),
      );

      final List<double> heights = spacerHeights(tester);
      expect(heights, contains(12));
      expect(heights, isNot(contains(20)));
    });

    testWidgets('a nested list item is keyed by li, not the enclosing ul', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- parent\n  - nested\n- sibling',
            styleSheet: MarkdownStyleSheet(
              blockSpacing: 4,
              listSpacing: 6,
              blockSpacingByTag: <String, double>{'li': 30},
            ),
          ),
        ),
      );

      final List<double> heights = spacerHeights(tester);
      // The gap between an item's text and its nested list belongs to the item.
      expect(heights, contains(30));
      expect(heights, isNot(contains(4)));
    });
  });

  group('blockSpacingByTag on MarkdownStyleSheet', () {
    test('copyWith carries the map', () {
      const Map<String, double> spacing = <String, double>{'h1': 20};
      final MarkdownStyleSheet style = MarkdownStyleSheet().copyWith(blockSpacingByTag: spacing);
      expect(style.blockSpacingByTag, spacing);
    });

    test('merge carries the map', () {
      final MarkdownStyleSheet base = MarkdownStyleSheet.fromTheme(ThemeData.light().copyWith(textTheme: textTheme));
      final MarkdownStyleSheet merged = base.merge(base.copyWith(blockSpacingByTag: <String, double>{'h1': 20}));
      expect(merged.blockSpacingByTag, <String, double>{'h1': 20});
    });

    test('equality compares the map by value', () {
      final MarkdownStyleSheet a = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'h1': 20});
      final MarkdownStyleSheet b = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'h1': 20});
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('different maps are not equal', () {
      final MarkdownStyleSheet a = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'h1': 20});
      final MarkdownStyleSheet b = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'h1': 12});
      expect(a, isNot(b));
    });

    test('the map is copied and unmodifiable', () {
      final Map<String, double> source = <String, double>{'h1': 20};
      final MarkdownStyleSheet style = MarkdownStyleSheet(blockSpacingByTag: source);
      source['h1'] = 99;
      expect(style.blockSpacingByTag, <String, double>{'h1': 20});
      expect(() => style.blockSpacingByTag!['h2'] = 1, throwsUnsupportedError);
    });
  });
}
