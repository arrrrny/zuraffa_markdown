// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/src/anchor.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('markdownAnchorId', () {
    test('drops HTML tags of any length and an HTML comment', () {
      expect(markdownAnchorId('<strong>Hello</strong>'), 'hello');
      expect(markdownAnchorId('<!-- note -->Hello'), 'hello');
    });

    test('drops <, =, *, / and + as punctuation', () {
      expect(markdownAnchorId('a < b = c * d / e + f'), 'a--b--c--d--e--f');
    });

    test('drops general and supplemental punctuation block characters', () {
      expect(markdownAnchorId('a\u2013b\u2E10c'), 'abc');
    });
  });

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
      // Built is not enough: the heading must be inside the viewport.
      final Rect listRect = tester.getRect(find.byType(ListView));
      final Rect headingRect = tester.getRect(find.textContaining('Target heading'));
      expect(headingRect.top, greaterThanOrEqualTo(listRect.top - 0.5));
      expect(headingRect.bottom, lessThanOrEqualTo(listRect.bottom + 0.5));
      expect(tapped, isEmpty);
    });

    testWidgets('a fragment link reveals a heading nested in a blockquote', (WidgetTester tester) async {
      final String filler = List<String>.filled(60, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(boilerplate(Markdown(data: '[Go](#nested)\n\n$filler\n\n> ## Nested')));

      expect(find.textContaining('Nested', skipOffstage: false), findsNothing);

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(find.textContaining('Nested'), findsOneWidget);
      final Rect listRect = tester.getRect(find.byType(ListView));
      final Rect headingRect = tester.getRect(find.textContaining('Nested'));
      expect(headingRect.top, greaterThanOrEqualTo(listRect.top - 0.5));
      expect(headingRect.bottom, lessThanOrEqualTo(listRect.bottom + 0.5));
    });

    testWidgets('a fragment link reveals a heading above the viewport', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(60, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(
        boilerplate(Markdown(controller: controller, data: '## Target\n\n$filler\n\n[Go](#target)')),
      );

      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.textContaining('Target', skipOffstage: false), findsNothing);

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(find.textContaining('Target'), findsOneWidget);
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

    testWidgets('an anchor link is tappable without onTapLink', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(40, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(
        boilerplate(
          SingleChildScrollView(
            controller: controller,
            child: MarkdownBody(data: '[x](#target)\n\n$filler\n\n## Target'),
          ),
        ),
      );

      expect(controller.offset, 0);
      // An anchor-only link keeps the text's natural layout (no 48px target is
      // reserved), so the tap lands on the glyph itself.
      final Rect textRect = tester.getRect(find.byType(RichText).first);
      await tester.tapAt(textRect.center);
      await tester.pumpAndSettle();

      expect(controller.offset, greaterThan(0));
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
