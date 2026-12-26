// Paired TDD test for the builder/element_build_ops.dart part (split from
// builder.dart, commit 762f2c7). Pure refactor: behaviour is covered here and
// through the facade in test/builder_test.dart.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../utils.dart';

void main() => defineTests();

void defineTests() {
  group('builder/element_build_ops', () {
    testWidgets('builds a table with the expected grid', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '|H1|H2|\n|---|---|\n|a|b|')));
      expectTableSize(2, 2);
    });

    testWidgets('builds a checkbox for a checked task via checkboxBuilder (_buildCheckbox)', (
      WidgetTester tester,
    ) async {
      final List<bool> states = <bool>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- [ ] todo\n- [x] done',
            checkboxBuilder: (bool value) {
              states.add(value);
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );
      expect(states, <bool>[false, true]);
    });
  });
}
