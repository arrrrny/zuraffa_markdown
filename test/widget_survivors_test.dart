// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('mutation survivors in the widget layer', () {
    // The preserved blank line is the only positive-height SizedBox the
    // builder emits with zero block spacing, so counting them counts the
    // extra blank lines a document kept.
    Future<int> preservedBlankLines(WidgetTester tester, String data) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            key: UniqueKey(),
            data: data,
            styleSheet: MarkdownStyleSheet(blockSpacing: 0, p: const TextStyle(fontSize: 10)),
          ),
        ),
      );
      return tester.widgetList<SizedBox>(find.byType(SizedBox)).where((SizedBox box) => (box.height ?? 0) > 0).length;
    }

    testWidgets('extra blank lines between paragraphs are preserved', (WidgetTester tester) async {
      expect(await preservedBlankLines(tester, 'a\n\nb'), 0);
      expect(await preservedBlankLines(tester, 'a\n\n\n\nb'), 2);
      expect(await preservedBlankLines(tester, 'a\n\n\n\n\nb'), 3);
    });

    testWidgets('blank lines after a code fence are preserved', (WidgetTester tester) async {
      const String opening = '```\ncode\n';

      // A closing fence of the same length still closes the block.
      expect(await preservedBlankLines(tester, '$opening```\n\n\n\nafter'), 2);
      // A longer closing fence closes it too.
      expect(await preservedBlankLines(tester, '$opening````\n\n\n\nafter'), 2);
    });

    testWidgets('a fence-like line that does not close the block keeps the blanks', (WidgetTester tester) async {
      const String opening = '```\ncode\n';

      // A different fence character never closes a backtick fence.
      expect(await preservedBlankLines(tester, '$opening~~~\n\n\n\nafter'), 0);
      // A closing fence with an info string never closes the block.
      expect(await preservedBlankLines(tester, '$opening```dart\n\n\n\nafter'), 0);
    });

    testWidgets('a blank run next to a container line is not preserved', (WidgetTester tester) async {
      for (final String next in <String>['+ item', '- item', '* item', ' indented', '> quote']) {
        expect(await preservedBlankLines(tester, 'a\n\n\n\n$next'), 0, reason: 'next line: $next');
      }
      for (final String previous in <String>['+ item', '> quote']) {
        expect(await preservedBlankLines(tester, '$previous\n\n\n\na'), 0, reason: 'previous line: $previous');
      }
    });

    testWidgets('task list checkboxes receive their checked state', (WidgetTester tester) async {
      final List<bool> states = <bool>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- [x] done\n- [ ] todo',
            checkboxBuilder: (bool value) {
              states.add(value);
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(states, <bool>[true, false]);
    });

    testWidgets('the package task list syntax reads its checkbox', (WidgetTester tester) async {
      final List<bool> states = <bool>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- [x] done',
            extensionSet: md.ExtensionSet.none,
            inlineSyntaxes: <md.InlineSyntax>[TaskListSyntax()],
            checkboxBuilder: (bool value) {
              states.add(value);
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(states, <bool>[true]);
    });

    testWidgets('a relaxed run that ends the source is not read past it', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '**a:**', relaxedEmphasis: true)));

      expect(tester.takeException(), isNull);
      expect(tester.widget<Text>(find.byType(Text)).textSpan!.toPlainText(), 'a:');
    });
  });
}
