// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Hard Line Breaks', () {
    testWidgets(
      // Example 654 from GFM.
      'two spaces at end of line',
      (WidgetTester tester) async {
        const String data = 'foo  \nbar';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, 'foo\nbar');
      },
    );

    testWidgets(
      // Example 655 from GFM.
      'backslash at end of line',
      (WidgetTester tester) async {
        const String data = 'foo\\\nbar';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, 'foo\nbar');
      },
    );

    testWidgets(
      // Example 656 from GFM.
      'more than two spaces at end of line',
      (WidgetTester tester) async {
        const String data = 'foo       \nbar';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, 'foo\nbar');
      },
    );

    testWidgets(
      // Example 657 from GFM.
      'leading spaces at beginning of next line are ignored',
      (WidgetTester tester) async {
        const String data = 'foo  \n     bar';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, 'foo\nbar');
      },
    );

    testWidgets(
      // Example 658 from GFM.
      'leading spaces at beginning of next line are ignored',
      (WidgetTester tester) async {
        const String data = 'foo\\\n     bar';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, 'foo\nbar');
      },
    );

    testWidgets(
      // Example 659 from GFM.
      'two spaces line break inside emphasis',
      (WidgetTester tester) async {
        const String data = '*foo  \nbar*';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder textFinder = find.byType(Text);
        expect(textFinder, findsOneWidget);

        final Text textWidget = textFinder.evaluate().first.widget as Text;
        final String text = textWidget.textSpan!.toPlainText();
        expect(text, 'foo\nbar');

        // There should be three spans of text.
        final TextSpan textSpan = textWidget.textSpan! as TextSpan;
        expect(textSpan, isNotNull);
        expect(textSpan.children!.length == 3, isTrue);

        // First text span has italic style with normal weight.
        final InlineSpan firstSpan = textSpan.children![0];
        expectTextSpanStyle(firstSpan as TextSpan, FontStyle.italic, FontWeight.normal);

        // Second span is just the newline character with no font style or weight.

        // Third text span has italic style with normal weight.
        final InlineSpan thirdSpan = textSpan.children![2];
        expectTextSpanStyle(thirdSpan as TextSpan, FontStyle.italic, FontWeight.normal);
      },
    );

    testWidgets(
      // Example 660 from GFM.
      'backslash line break inside emphasis',
      (WidgetTester tester) async {
        const String data = '*foo\\\nbar*';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder textFinder = find.byType(Text);
        expect(textFinder, findsOneWidget);

        final Text textWidget = textFinder.evaluate().first.widget as Text;
        final String text = textWidget.textSpan!.toPlainText();
        expect(text, 'foo\nbar');

        // There should be three spans of text.
        final TextSpan textSpan = textWidget.textSpan! as TextSpan;
        expect(textSpan, isNotNull);
        expect(textSpan.children!.length == 3, isTrue);

        // First text span has italic style with normal weight.
        final InlineSpan firstSpan = textSpan.children![0];
        expectTextSpanStyle(firstSpan as TextSpan, FontStyle.italic, FontWeight.normal);

        // Second span is just the newline character with no font style or weight.

        // Third text span has italic style with normal weight.
        final InlineSpan thirdSpan = textSpan.children![2];
        expectTextSpanStyle(thirdSpan as TextSpan, FontStyle.italic, FontWeight.normal);
      },
    );

    testWidgets(
      // Example 661 from GFM.
      'two space line break does not occur in code span',
      (WidgetTester tester) async {
        const String data = '`code  \nspan`';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder textFinder = find.byType(Text);
        expect(textFinder, findsOneWidget);

        final Text textWidget = textFinder.evaluate().first.widget as Text;
        final String text = textWidget.textSpan!.toPlainText();
        expect(text, 'code   span');

        final TextSpan textSpan = textWidget.textSpan! as TextSpan;
        expect(textSpan, isNotNull);
        expect(textSpan.style, isNotNull);
        expect(textSpan.style!.fontFamily == 'monospace', isTrue);
      },
    );

    testWidgets(
      // Example 662 from GFM.
      'backslash line break does not occur in code span',
      (WidgetTester tester) async {
        const String data = '`code\\\nspan`';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder textFinder = find.byType(Text);
        expect(textFinder, findsOneWidget);

        final Text textWidget = textFinder.evaluate().first.widget as Text;
        final String text = textWidget.textSpan!.toPlainText();
        expect(text, r'code\ span');

        final TextSpan textSpan = textWidget.textSpan! as TextSpan;
        expect(textSpan, isNotNull);
        expect(textSpan.style, isNotNull);
        expect(textSpan.style!.fontFamily == 'monospace', isTrue);
      },
    );

    testWidgets(
      // Example 665 from GFM.
      'backslash at end of paragraph is ignored',
      (WidgetTester tester) async {
        const String data = r'foo\';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, r'foo\');
      },
    );

    testWidgets(
      // Example 666 from GFM.
      'two spaces at end of paragraph is ignored',
      (WidgetTester tester) async {
        const String data = 'foo  ';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, 'foo');
      },
    );

    testWidgets(
      // Example 667 from GFM.
      'backslash at end of header is ignored',
      (WidgetTester tester) async {
        const String data = r'### foo\';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, r'foo\');
      },
    );

    testWidgets(
      // Example 668 from GFM.
      'two spaces at end of header is ignored',
      (WidgetTester tester) async {
        const String data = '### foo  ';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, 'foo');
      },
    );
  });

  group('Soft Line Breaks', () {
    testWidgets(
      // Example 669 from GFM. A soft line break renders as a line break:
      // CommonMark allows either a space or a line break, and Flutter text
      // shows the line the reader typed.
      'lines of text in paragraph',
      (WidgetTester tester) async {
        const String data = 'foo\nbaz';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, 'foo\nbaz');
      },
    );

    testWidgets(
      // Example 670 from GFM.
      'spaces at beginning and end of lines of text in paragraph are removed',
      (WidgetTester tester) async {
        const String data = 'foo \n baz';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Finder richTextFinder = find.byType(RichText);
        expect(richTextFinder, findsOneWidget);

        final RichText richText = richTextFinder.evaluate().first.widget as RichText;
        final String text = richText.text.toPlainText();
        expect(text, 'foo\nbaz');
      },
    );
  });

  group('Preserved Blank Lines', () {
    Finder paragraph(String text) => find.byWidgetPredicate(
      (Widget widget) => widget is RichText && widget.text.toPlainText() == text,
      description: 'paragraph with text "$text"',
    );

    double gapBetween(WidgetTester tester, String first, String second) =>
        tester.getTopLeft(paragraph(second)).dy - tester.getBottomLeft(paragraph(first)).dy;

    double lineHeight(WidgetTester tester, String text) => tester.getSize(paragraph(text)).height;

    bool hasBlankLineMarker(WidgetTester tester) => tester
        .widgetList<RichText>(find.byType(RichText))
        .any((RichText widget) => widget.text.toPlainText().contains('\u200B'));

    testWidgets('two newlines remain a paragraph separator', (WidgetTester tester) async {
      const String data = 'a\n\nb';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectTextStrings(widgets, <String>['a', 'b']);
    });

    testWidgets('three newlines keep one blank line', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'a\n\nb')));
      final double separator = gapBetween(tester, 'a', 'b');

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'a\n\n\nb')));
      expect(hasBlankLineMarker(tester), isFalse);
      expect(find.byType(RichText), findsNWidgets(2));
      // Exactly one extra line of space, not a paragraph with block spacing on
      // both sides.
      expect(gapBetween(tester, 'a', 'b') - separator, moreOrLessEquals(lineHeight(tester, 'a'), epsilon: 0.01));
    });

    testWidgets('four newlines keep two blank lines', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'a\n\nb')));
      final double separator = gapBetween(tester, 'a', 'b');

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'a\n\n\n\nb')));
      expect(hasBlankLineMarker(tester), isFalse);
      expect(find.byType(RichText), findsNWidgets(2));
      expect(gapBetween(tester, 'a', 'b') - separator, moreOrLessEquals(2 * lineHeight(tester, 'a'), epsilon: 0.01));
    });

    testWidgets('preserved blank line honors styleSheet.textScaler', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.0)),
            child: MarkdownBody(
              data: 'a\n\n\nb',
              styleSheet: MarkdownStyleSheet(
                blockSpacing: 0,
                p: const TextStyle(fontSize: 10),
                textScaler: const TextScaler.linear(3.0),
              ),
            ),
          ),
        ),
      );

      final Finder paragraphA = paragraph('a');
      final double aBottom = tester.getBottomLeft(paragraphA).dy;
      final double bTop = tester.getTopLeft(paragraph('b')).dy;

      Finder? blankLine;
      for (int i = 0; i < find.byType(SizedBox).evaluate().length; i++) {
        final Finder candidate = find.byType(SizedBox).at(i);
        if (tester.getTopLeft(candidate).dy >= aBottom - 1 && tester.getTopLeft(candidate).dy < bTop) {
          blankLine = candidate;
          break;
        }
      }
      expect(blankLine, isNotNull, reason: 'expected a blank-line SizedBox between the paragraphs');

      final double blankLineHeight = tester.getSize(blankLine!).height;
      final double renderedLineHeight = tester.getSize(paragraphA).height;
      expect(blankLineHeight, moreOrLessEquals(renderedLineHeight, epsilon: 1.0));
    });

    testWidgets('blank lines inside a fenced code block are untouched', (WidgetTester tester) async {
      const String data = '```\na\n\n\nb\n```';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectTextStrings(widgets, <String>['a\n\n\nb']);
    });

    testWidgets('a fence-like line with an info string does not end a fenced code block', (WidgetTester tester) async {
      // A "```js" line inside an open fence is code content, not a closer.
      const String data = '```\n```js\ncode\n\n\n\nmore\n```';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectTextStrings(widgets, <String>['```js\ncode\n\n\n\nmore']);
      expect(widgets.whereType<RichText>().any((RichText w) => w.text.toPlainText().contains('\u200B')), isFalse);
    });

    testWidgets('blank lines inside tab-indented code blocks are untouched', (WidgetTester tester) async {
      const String data = '\tcode\n\n\n\n\tmore';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectTextStrings(widgets, <String>['code\n\n\n\nmore']);
      expect(widgets.whereType<RichText>().any((RichText w) => w.text.toPlainText().contains('\u200B')), isFalse);
    });

    testWidgets('blank lines between list items do not split the list', (WidgetTester tester) async {
      const String data = '- a\n\n\n- b';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectTextStrings(widgets, <String>['•', 'a', '•', 'b']);
      expect(widgets.whereType<RichText>().any((RichText w) => w.text.toPlainText().contains('\u200B')), isFalse);
    });
  });

  group('HTML Line Breaks', () {
    // https://github.com/arrrrny/zuraffa_markdown/issues/78
    testWidgets('inline <br/> produces a hard line break', (WidgetTester tester) async {
      const String data = 'Hello ABC, <br/> I would like to thank you.';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Finder richTextFinder = find.byType(RichText);
      expect(richTextFinder, findsOneWidget);

      final RichText richText = richTextFinder.evaluate().first.widget as RichText;
      final String text = richText.text.toPlainText();
      expect(text, 'Hello ABC, \nI would like to thank you.');
    });

    testWidgets('inline <br /> produces a hard line break', (WidgetTester tester) async {
      const String data = 'Hello ABC, <br /> I would like to thank you.';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Finder richTextFinder = find.byType(RichText);
      expect(richTextFinder, findsOneWidget);

      final RichText richText = richTextFinder.evaluate().first.widget as RichText;
      final String text = richText.text.toPlainText();
      expect(text, 'Hello ABC, \nI would like to thank you.');
    });

    testWidgets('inline <br> produces a hard line break', (WidgetTester tester) async {
      const String data = 'Hello ABC, <br> I would like to thank you.';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Finder richTextFinder = find.byType(RichText);
      expect(richTextFinder, findsOneWidget);

      final RichText richText = richTextFinder.evaluate().first.widget as RichText;
      final String text = richText.text.toPlainText();
      expect(text, 'Hello ABC, \nI would like to thank you.');
    });

    testWidgets('<br/> in a code span is not a line break', (WidgetTester tester) async {
      const String data = '`code <br/> span`';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Finder textFinder = find.byType(Text);
      expect(textFinder, findsOneWidget);

      final Text textWidget = textFinder.evaluate().first.widget as Text;
      expect(textWidget.textSpan!.toPlainText(), 'code <br/> span');
    });

    testWidgets('<br/> in a fenced code block is not a line break', (WidgetTester tester) async {
      const String data = '```\nfoo<br/>bar\n```';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Finder richTextFinder = find.byType(RichText);
      expect(richTextFinder, findsOneWidget);

      final RichText richText = richTextFinder.evaluate().first.widget as RichText;
      expect(richText.text.toPlainText(), 'foo<br/>bar');
    });
  });
}
