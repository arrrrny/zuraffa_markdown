// Paired TDD test for the builder/base.dart part (split from builder.dart,
// commit 762f2c7). Pure refactor: behaviour is covered here and through the
// facade in test/builder_test.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../utils.dart';

void main() => defineTests();

void defineTests() {
  group('builder/base', () {
    testWidgets('core build renders a heading and a paragraph', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '# Title\n\nBody text here')));
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('Body text here'), findsOneWidget);
    });
  });
}
