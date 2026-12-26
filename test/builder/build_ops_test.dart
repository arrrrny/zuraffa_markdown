// Paired TDD test for the builder/build_ops.dart part (split from builder.dart,
// commit 762f2c7). Pure refactor: behaviour is covered here and through the
// facade in test/builder_test.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../utils.dart';

void main() => defineTests();

void defineTests() {
  group('builder/build_ops', () {
    testWidgets('opening elements and text render a heading and paragraph', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '# Head\n\nPlain body paragraph')));
      expect(find.text('Head'), findsOneWidget);
      expect(find.text('Plain body paragraph'), findsOneWidget);
    });
  });
}
