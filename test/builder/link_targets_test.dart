// Paired TDD test for the builder/link_targets.dart part (split from
// builder.dart, commit 762f2c7). Pure refactor: behaviour is covered here and
// through the facade in test/builder_test.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../utils.dart';

void main() => defineTests();

void defineTests() {
  group('builder/link_targets', () {
    testWidgets('link tap target routes to onTapLink with the href', (WidgetTester tester) async {
      final results = <MarkdownLink>[];
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: '[Link](href)',
            onTapLink: (String text, String? href, String? title) =>
                results.add(MarkdownLink(text, href, title ?? '')),
          ),
        ),
      );
      await tester.tap(find.text('Link'));
      await tester.pump();
      expect(results, isNotEmpty);
      expect(results.any((l) => l == const MarkdownLink('Link', 'href')), isTrue);
    });
  });
}
