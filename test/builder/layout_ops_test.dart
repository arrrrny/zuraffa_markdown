// Paired TDD test for the builder/layout_ops.dart part (split from builder.dart,
// commit 762f2c7). Pure refactor: behaviour is covered here and through the
// facade in test/builder_test.dart.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../utils.dart';

List<double> spacerHeights(WidgetTester tester) => tester
    .widgetList<SizedBox>(find.descendant(of: find.byType(Column), matching: find.byType(SizedBox)))
    .map((SizedBox box) => box.height)
    .whereType<double>()
    .toList();

void main() => defineTests();

void defineTests() {
  group('builder/layout_ops', () {
    testWidgets('italic emphasis builds a rich text span (_buildRichText)', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '*foo bar*')));
      final Text textWidget = tester.widget(find.byType(Text));
      expectTextSpanStyle(textWidget.textSpan! as TextSpan, FontStyle.italic, FontWeight.normal);
    });

    testWidgets('block spacing applies per-tag spacing (_lineHeight/_blockSpacingForTag)', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '# Heading\n\nParagraph',
            styleSheet: MarkdownStyleSheet(blockSpacing: 4, blockSpacingByTag: {'h1': 20}),
          ),
        ),
      );
      final heights = spacerHeights(tester);
      expect(heights, contains(20));
      expect(heights, isNot(contains(4)));
    });
  });
}
