// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Unordered List', () {
    testWidgets('simple 3 item list', (WidgetTester tester) async {
      const String data = '- Item 1\n- Item 2\n- Item 3';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = tester.allWidgets;
      expectTextStrings(widgets, <String>['•', 'Item 1', '•', 'Item 2', '•', 'Item 3']);
    });

    testWidgets('empty list item', (WidgetTester tester) async {
      const String data = '- \n- Item 2\n- Item 3';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = tester.allWidgets;
      expectTextStrings(widgets, <String>['•', '•', 'Item 2', '•', 'Item 3']);
    });

    testWidgets(
      // A lone hyphen after a paragraph is a setext heading underline, not an
      // empty list item that swallows the paragraph (issue #17).
      'hyphen after a paragraph keeps the paragraph text',
      (WidgetTester tester) async {
        const String data = 'Best Regards,  \nSally McMahon\n-';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Iterable<Widget> widgets = tester.allWidgets;
        expectTextStrings(widgets, <String>['Best Regards,\nSally McMahon']);
      },
    );

    testWidgets(
      // Example 236 from the GitHub Flavored Markdown specification.
      'leading space are ignored',
      (WidgetTester tester) async {
        const String data = ' -    one\n\n        two';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Iterable<Widget> widgets = tester.allWidgets;
        expectTextStrings(widgets, <String>['•', 'one', 'two']);
      },
    );

    testWidgets('leading spaces are ignored (non-paragraph test case)', (WidgetTester tester) async {
      const String data = '- one\n-  two\n-   three';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = tester.allWidgets;
      expectTextStrings(widgets, <String>['•', 'one', '•', 'two', '•', 'three']);
    });

    testWidgets('custom bullet builder', (WidgetTester tester) async {
      const String data = '* Item 1\n   * Item 2\n      * Item 3\n   * Item 4\n* Item 5';
      Widget builder(MarkdownBulletParameters parameters) => Text(
        '${parameters.index} ${parameters.style == BulletStyle.orderedList ? 'ordered' : 'unordered'} ${parameters.nestLevel}',
      );

      await tester.pumpWidget(boilerplate(Markdown(data: data, bulletBuilder: builder)));

      final Iterable<Widget> widgets = tester.allWidgets;

      expectTextStrings(widgets, <String>[
        '0 unordered 0',
        'Item 1',
        '0 unordered 1',
        'Item 2',
        '0 unordered 2',
        'Item 3',
        '1 unordered 1',
        'Item 4',
        '1 unordered 0',
        'Item 5',
      ]);
    });

    testWidgets('custom bullet builder without intrinsic dimensions', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- Item 1',
            bulletBuilder: (MarkdownBulletParameters parameters) => LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) => const SizedBox(width: 4, height: 4),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('Ordered List', () {
    testWidgets('2 distinct ordered lists with separate index values', (WidgetTester tester) async {
      const String data =
          '1. Item 1\n1. Item 2\n2. Item 3\n\n\n'
          '10. Item 10\n13. Item 11';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = tester.allWidgets;
      expectTextStrings(widgets, <String>[
        '1.',
        'Item 1',
        '2.',
        'Item 2',
        '3.',
        'Item 3',
        '4.',
        'Item 10',
        '5.',
        'Item 11',
      ]);
    });

    testWidgets('leading space are ignored', (WidgetTester tester) async {
      const String data = ' 1.    one\n\n       two';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = tester.allWidgets;
      expectTextStrings(widgets, <String>['1.', 'one', 'two']);
    });

    testWidgets('custom bullet builder', (WidgetTester tester) async {
      const String data = '1. Item 1\n   1. Item 2\n      1. Item 3\n   1. Item 4\n1. Item 5';
      Widget builder(MarkdownBulletParameters parameters) => Text(
        '${parameters.index} ${parameters.style == BulletStyle.orderedList ? 'ordered' : 'unordered'} ${parameters.nestLevel}',
      );

      await tester.pumpWidget(boilerplate(Markdown(data: data, bulletBuilder: builder)));

      final Iterable<Widget> widgets = tester.allWidgets;

      expectTextStrings(widgets, <String>[
        '0 ordered 0',
        'Item 1',
        '0 ordered 1',
        'Item 2',
        '0 ordered 2',
        'Item 3',
        '1 ordered 1',
        'Item 4',
        '1 ordered 0',
        'Item 5',
      ]);
    });

    testWidgets('ordinal keeps its full width when text is scaled', (WidgetTester tester) async {
      const String data =
          '1. Item 1\n2. Item 2\n3. Item 3\n4. Item 4\n5. Item 5\n'
          '6. Item 6\n7. Item 7\n8. Item 8\n9. Item 9\n10. Item 10';

      await tester.pumpWidget(
        boilerplate(
          Builder(
            builder: (BuildContext context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2.0)),
              child: MarkdownBody(data: data),
            ),
          ),
        ),
      );

      final RenderParagraph ordinal = tester.renderObject<RenderParagraph>(find.text('10.'));
      final List<TextBox> boxes = ordinal.getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 3));

      expect(
        boxes.map((TextBox box) => box.top).toSet(),
        hasLength(1),
        reason: 'a scaled ordinal must stay on one line instead of wrapping its period',
      );
      final RenderBox markerCell = tester.renderObject<RenderBox>(
        find.ancestor(of: find.text('10.'), matching: find.byType(IntrinsicWidth)),
      );
      final double indentWidth = tester
          .widget<ConstrainedBox>(find.ancestor(of: find.text('10.'), matching: find.byType(ConstrainedBox)).first)
          .constraints
          .minWidth;
      expect(
        markerCell.size.width,
        greaterThan(indentWidth),
        reason: 'a scaled two-digit ordinal must grow the marker cell past the indent',
      );
      expect(tester.takeException(), isNull, reason: 'the list row must not overflow');
    });
  });

  group('List marker alignment', () {
    testWidgets('ordered markers default to right alignment', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '1. Item 1')));

      expect(tester.widget<Text>(find.text('1.')).textAlign, TextAlign.right);
    });

    testWidgets('unordered markers default to center alignment', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '- Item 1')));

      expect(tester.widget<Text>(find.text('•')).textAlign, TextAlign.center);
    });

    testWidgets('listBulletTextAlign overrides the ordered marker alignment', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '1. Item 1',
            styleSheet: MarkdownStyleSheet(listBulletTextAlign: TextAlign.left),
          ),
        ),
      );

      expect(tester.widget<Text>(find.text('1.')).textAlign, TextAlign.left);
    });

    testWidgets('listBulletTextAlign overrides the unordered marker alignment', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- Item 1',
            styleSheet: MarkdownStyleSheet(listBulletTextAlign: TextAlign.right),
          ),
        ),
      );

      expect(tester.widget<Text>(find.text('•')).textAlign, TextAlign.right);
    });

    testWidgets('copyWith carries listBulletTextAlign', (WidgetTester tester) async {
      final MarkdownStyleSheet themed = MarkdownStyleSheet.fromTheme(ThemeData.light().copyWith(textTheme: textTheme));

      final MarkdownStyleSheet copied = themed.copyWith(listBulletTextAlign: TextAlign.left);
      expect(copied.listBulletTextAlign, TextAlign.left);
    });
  });

  group('Task List', () {
    testWidgets('simple 2 item task list', (WidgetTester tester) async {
      const String data = '- [x] Item 1\n- [ ] Item 2';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = tester.allWidgets;

      expectTextStrings(widgets, <String>[
        String.fromCharCode(Icons.check_box.codePoint),
        'Item 1',
        String.fromCharCode(Icons.check_box_outline_blank.codePoint),
        'Item 2',
      ]);
    });

    testWidgets('custom bullet builder', (WidgetTester tester) async {
      const String data = '* Item 1\n* Item 2\n1) Item 3\n2) Item 4';
      Widget builder(MarkdownBulletParameters parameters) =>
          Text('${parameters.index} ${parameters.style == BulletStyle.orderedList ? 'ordered' : 'unordered'}');

      await tester.pumpWidget(boilerplate(Markdown(data: data, bulletBuilder: builder)));

      final Iterable<Widget> widgets = tester.allWidgets;

      expectTextStrings(widgets, <String>[
        '0 unordered',
        'Item 1',
        '1 unordered',
        'Item 2',
        '0 ordered',
        'Item 3',
        '1 ordered',
        'Item 4',
      ]);
    });

    testWidgets('custom checkbox builder', (WidgetTester tester) async {
      const String data = '- [x] Item 1\n- [ ] Item 2';
      Widget builder(bool checked) => Text('$checked');

      await tester.pumpWidget(boilerplate(Markdown(data: data, checkboxBuilder: builder)));

      final Iterable<Widget> widgets = tester.allWidgets;

      expectTextStrings(widgets, <String>['true', 'Item 1', 'false', 'Item 2']);
    });
  });

  group('list spacing and padding', () {
    List<double> spacerHeights(WidgetTester tester) => tester
        .widgetList<SizedBox>(find.descendant(of: find.byType(Column), matching: find.byType(SizedBox)))
        .map((SizedBox box) => box.height)
        .whereType<double>()
        .toList();

    // Every Padding that wraps the list's own Column.
    Iterable<EdgeInsetsGeometry> paddingsAroundList(WidgetTester tester) {
      final Finder listColumn = find.ancestor(of: find.text('Item 1'), matching: find.byType(Column)).first;
      return tester
          .widgetList<Padding>(find.ancestor(of: listColumn, matching: find.byType(Padding)))
          .map((Padding padding) => padding.padding);
    }

    testWidgets('listSpacing separates list items instead of blockSpacing', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(data: '- Item 1\n- Item 2', styleSheet: MarkdownStyleSheet(blockSpacing: 8, listSpacing: 20)),
        ),
      );

      final List<double> heights = spacerHeights(tester);
      expect(heights, contains(20));
      expect(heights, isNot(contains(8)));
    });

    testWidgets('listSpacing separates ordered list items', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(data: '1. Item 1\n2. Item 2', styleSheet: MarkdownStyleSheet(blockSpacing: 8, listSpacing: 20)),
        ),
      );

      final List<double> heights = spacerHeights(tester);
      expect(heights, contains(20));
      expect(heights, isNot(contains(8)));
    });

    testWidgets('listSpacing applies between nested list items', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- Item 1\n  - Nested 1\n  - Nested 2',
            styleSheet: MarkdownStyleSheet(blockSpacing: 8, listSpacing: 20),
          ),
        ),
      );

      expect(spacerHeights(tester), contains(20));
    });

    testWidgets('explicit listSpacing of zero does not fall back to blockSpacing', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(data: '- Item 1\n- Item 2', styleSheet: MarkdownStyleSheet(blockSpacing: 8, listSpacing: 0)),
        ),
      );

      final List<double> heights = spacerHeights(tester);
      expect(heights, contains(0));
      expect(heights, isNot(contains(8)));
    });

    testWidgets('listSpacing falls back to blockSpacing when unset', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: '- Item 1\n- Item 2', styleSheet: MarkdownStyleSheet(blockSpacing: 8))),
      );

      expect(spacerHeights(tester), contains(8));
    });

    testWidgets('listPadding pads the list block', (WidgetTester tester) async {
      const EdgeInsets padding = EdgeInsets.fromLTRB(1, 2, 3, 4);
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- Item 1\n- Item 2',
            styleSheet: MarkdownStyleSheet(listPadding: padding),
          ),
        ),
      );

      expect(paddingsAroundList(tester), contains(padding));
    });

    testWidgets('listPadding defaults to no padding', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '- Item 1\n- Item 2')));

      expect(paddingsAroundList(tester), everyElement(EdgeInsets.zero));
    });

    testWidgets('copyWith and merge carry listSpacing and listPadding', (WidgetTester tester) async {
      const EdgeInsets padding = EdgeInsets.all(4);
      final MarkdownStyleSheet themed = MarkdownStyleSheet.fromTheme(ThemeData.light().copyWith(textTheme: textTheme));

      final MarkdownStyleSheet copied = themed.copyWith(listSpacing: 20, listPadding: padding);
      expect(copied.listSpacing, 20);
      expect(copied.listPadding, padding);

      final MarkdownStyleSheet merged = themed.merge(themed.copyWith(listSpacing: 12, listPadding: padding));
      expect(merged.listSpacing, 12);
      expect(merged.listPadding, padding);
    });
  });

  group('fitContent', () {
    testWidgets('uses maximum width when false', (WidgetTester tester) async {
      const String data = '- Foo\n- Bar';

      await tester.pumpWidget(
        boilerplate(const Column(children: <Widget>[MarkdownBody(fitContent: false, data: data)])),
      );

      final double screenWidth = find.byType(Column).evaluate().first.size!.width;
      final double markdownBodyWidth = find.byType(MarkdownBody).evaluate().single.size!.width;

      expect(markdownBodyWidth, equals(screenWidth));
    });

    testWidgets('uses minimum width when true', (WidgetTester tester) async {
      const String data = '- Foo\n- Bar';

      await tester.pumpWidget(boilerplate(const Column(children: <Widget>[MarkdownBody(data: data)])));

      final double screenWidth = find.byType(Column).evaluate().first.size!.width;
      final double markdownBodyWidth = find.byType(MarkdownBody).evaluate().single.size!.width;

      expect(markdownBodyWidth, lessThan(screenWidth));
    });
  });
}
