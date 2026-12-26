// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// Regression tests for the unknown-container bookkeeping in
// `MarkdownBuilder.visitElementAfter` (issue #21): the guard for a container
// that closes with too few inlines must flush the pending frame's children and
// reset the block tag, not silently drop them.

import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

class DivBlockSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^@@div@@$');

  @override
  bool canParse(md.BlockParser parser) => parser.current.content == '@@div@@';

  @override
  md.Node parse(md.BlockParser parser) {
    parser.advance();
    return md.Element('div', <md.Node>[
      md.Text('before'),
      md.Element('p', <md.Node>[md.Text('para')]),
      md.Text('after'),
    ]);
  }
}

void main() => defineTests();

void defineTests() {
  group('unknown container', () {
    testWidgets('an alert does not leak its block tag into the next paragraph', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Markdown(
              data: '> [!NOTE]\n> alert body\n\nTrailing paragraph.',
              extensionSet: md.ExtensionSet.gitHubWeb,
              styleSheet: MarkdownStyleSheet(textAlign: WrapAlignment.end, pPadding: EdgeInsets.all(3)),
            ),
          ),
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
      });
      final Finder trailing = find.byWidgetPredicate(
        (Widget w) => w is RichText && w.text.toPlainText().contains('Trailing paragraph.'),
      );
      expect(trailing, findsOneWidget);
      final Wrap wrap = tester.widgetList<Wrap>(find.ancestor(of: trailing, matching: find.byType(Wrap))).first;
      expect(wrap.alignment, WrapAlignment.end);
      final Iterable<Padding> paddings = tester.widgetList<Padding>(
        find.ancestor(of: trailing, matching: find.byType(Padding)),
      );
      expect(paddings.any((Padding p) => p.padding == EdgeInsets.all(3)), isTrue);
    });

    testWidgets('closing flushes every pending inline child', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Markdown(
              data: '> @@div@@',
              extensionSet: md.ExtensionSet.none,
              blockSyntaxes: <md.BlockSyntax>[DivBlockSyntax()],
            ),
          ),
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
      });
      expect(tester.takeException(), isNull);
      final List<String> rendered = tester.allWidgets
          .whereType<RichText>()
          .map((RichText w) => w.text.toPlainText())
          .where((String t) => t.isNotEmpty)
          .toList();
      expect(rendered, containsAllInOrder(<String>['before', 'para', 'after']));
    });
  });
}
