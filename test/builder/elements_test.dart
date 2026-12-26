// Paired TDD test for the builder/elements.dart part (split from builder.dart,
// commit 762f2c7). Pure refactor: behaviour is covered here and through the
// facade in test/builder_test.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../utils.dart';

void main() => defineTests();

void defineTests() {
  group('builder/elements', () {
    testWidgets('the element tree renders a table grid with its cells', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '|H1|H2|\n|---|---|\n|a|b|')));
      expectTableSize(2, 2);
      expect(find.text('a'), findsOneWidget);
      expect(find.text('b'), findsOneWidget);
    });
  });
}
