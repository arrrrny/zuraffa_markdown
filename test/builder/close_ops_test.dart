// Paired TDD test for the builder/close_ops.dart part (split from builder.dart,
// commit 762f2c7). Pure refactor: behaviour is covered here and through the
// facade in test/builder_test.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../utils.dart';

void main() => defineTests();

void defineTests() {
  group('builder/close_ops', () {
    testWidgets('closing a blockquote renders its line and the following paragraph', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '> quoted line\n\nafter quote')));
      expect(find.text('quoted line'), findsOneWidget);
      expect(find.text('after quote'), findsOneWidget);
    });
  });
}
