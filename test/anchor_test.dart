// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Anchors', () {
    testWidgets('a fragment link scrolls its heading into view in a lazy list', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      final String filler = List<String>.filled(60, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: '[Go to the target](#target-heading)\n\n$filler\n\n## Target heading',
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      // The heading sits far below the viewport and is not built yet.
      expect(find.textContaining('Target heading', skipOffstage: false), findsNothing);

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(find.textContaining('Target heading'), findsOneWidget);
      expect(tapped, isEmpty);
    });

    testWidgets('heading anchors use GitHub-style ids', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data:
                '[punctuation](#hello-world) [formatting](#bold-heading) [encoded](#Hello%20World)'
                '\n\n## Hello, World!'
                '\n\n## **Bold** Heading',
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      for (final TapGestureRecognizer recognizer in _linkRecognizers(tester)) {
        recognizer.onTap!();
      }
      await tester.pumpAndSettle();

      expect(tapped, isEmpty);
    });

    testWidgets('repeated headings are suffixed and the suffix resolves', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data:
                '[first](#repeat) [second](#repeat-1) [missing](#repeat-2)'
                '\n\n## Repeat'
                '\n\n## Repeat',
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      for (final TapGestureRecognizer recognizer in _linkRecognizers(tester)) {
        recognizer.onTap!();
      }
      await tester.pumpAndSettle();

      expect(tapped, <String?>['#repeat-2']);
    });

    testWidgets('an unmatched fragment still reaches onTapLink', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[missing](#nowhere)\n\n## Present',
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(tapped, <String?>['#nowhere']);
    });

    testWidgets('anchorLinks: false keeps delivering fragments to onTapLink', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[go](#present)\n\n## Present',
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(tapped, <String?>['#present']);
    });

    testWidgets('a fragment in MarkdownBody scrolls an ancestor scroll view', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(40, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(
        boilerplate(
          SingleChildScrollView(
            controller: controller,
            child: MarkdownBody(data: '[go](#target)\n\n$filler\n\n## Target'),
          ),
        ),
      );

      expect(controller.offset, 0);
      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(controller.offset, greaterThan(0));
    });
  });
}

/// Every tap recognizer attached to a rendered link span, in document order.
List<TapGestureRecognizer> _linkRecognizers(WidgetTester tester) {
  final List<TapGestureRecognizer> recognizers = <TapGestureRecognizer>[];
  for (final Text text in tester.widgetList<Text>(find.byType(Text, skipOffstage: false))) {
    text.textSpan?.visitChildren((InlineSpan span) {
      if (span is TextSpan && span.recognizer is TapGestureRecognizer) {
        recognizers.add(span.recognizer! as TapGestureRecognizer);
      }
      return true;
    });
  }
  return recognizers;
}
