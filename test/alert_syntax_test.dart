// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// Regression tests for issue #21 (imported from upstream
// flutter_markdown_plus#59 / flutter/flutter#152082).
//
// `> [!NOTE]` alert syntax (from `md.ExtensionSet.gitHubWeb`) emits a `div`
// wrapping two `p` elements. The builder did not know that container: it left
// the inline stack inconsistent, so `_addAnonymousBlockIfNeeded` threw
// `Bad state: Too many elements` on `_inlines.single` and `visitElementAfter`
// threw `RangeError` on `_inlines.removeLast()`.

import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

void main() => defineTests();

void defineTests() {
  Future<void> pumpAlert(WidgetTester tester, String kind) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Markdown(data: '> [!$kind]\n> this does not work', extensionSet: md.ExtensionSet.gitHubWeb),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  group('GitHub alert syntax', () {
    testWidgets('> [!NOTE] does not crash and keeps its body text', (WidgetTester tester) async {
      await pumpAlert(tester, 'NOTE');
      expect(tester.takeException(), isNull);
      // The alert body must still render. `find.text` misses bare RichText,
      // so match on the plain text of every RichText instead.
      final Iterable<String> rendered = tester.allWidgets.whereType<RichText>().map(
        (RichText w) => w.text.toPlainText(),
      );
      expect(rendered, anyElement(contains('this does not work')));
    });

    testWidgets('every alert kind does not crash', (WidgetTester tester) async {
      for (final String kind in <String>['NOTE', 'TIP', 'IMPORTANT', 'WARNING', 'CAUTION']) {
        await pumpAlert(tester, kind);
        expect(tester.takeException(), isNull, reason: '> [!$kind] must not crash');
      }
    });

    testWidgets('an alert does not swallow the rest of the document', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Markdown(
              data: '# Heading\n\n> [!NOTE]\n> alert body\n\nTrailing paragraph.',
              extensionSet: md.ExtensionSet.gitHubWeb,
            ),
          ),
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
      });
      expect(tester.takeException(), isNull);
      expect(find.text('Trailing paragraph.'), findsOneWidget);
    });
  });
}
