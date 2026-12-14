// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Blockquote', () {
    testWidgets('simple one word blockquote', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '> quote')));

      final Iterable<Widget> widgets = tester.allWidgets;
      expectTextStrings(widgets, <String>['quote']);
    });

    testWidgets('soft wrapping in blockquote', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '> soft\n> wrap')));

      final Iterable<Widget> widgets = tester.allWidgets;
      expectTextStrings(widgets, <String>['soft\nwrap']);
    });

    testWidgets('should work with styling', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);
      final MarkdownStyleSheet styleSheet = MarkdownStyleSheet.fromTheme(theme);

      const String data =
          '> this is a link: [Markdown guide](https://www.markdownguide.org) and this is **bold** and *italic*';
      await tester.pumpWidget(boilerplate(MarkdownBody(data: data, styleSheet: styleSheet)));

      final Iterable<Widget> widgets = tester.allWidgets;
      final DecoratedBox blockQuoteContainer = tester.widget(find.byType(DecoratedBox));
      final Text quoteText = tester.widget(find.byType(Text));
      final List<TextSpan> styledTextParts = (quoteText.textSpan! as TextSpan).children!.cast<TextSpan>();

      expectTextStrings(widgets, <String>['this is a link: Markdown guide and this is bold and italic']);
      expect(
        (blockQuoteContainer.decoration as BoxDecoration).color,
        (styleSheet.blockquoteDecoration as BoxDecoration?)!.color,
      );
      expect(
        (blockQuoteContainer.decoration as BoxDecoration).borderRadius,
        (styleSheet.blockquoteDecoration as BoxDecoration?)!.borderRadius,
      );

      /// this is a link
      expect(styledTextParts[0].text, 'this is a link: ');
      expect(styledTextParts[0].style!.color, theme.textTheme.bodyMedium!.color);

      /// Markdown guide (link - should use link color)
      expect(styledTextParts[1].text, 'Markdown guide');
      expect(styledTextParts[1].style!.color, Colors.blue);

      /// and this is
      expect(styledTextParts[2].text, ' and this is ');
      expect(styledTextParts[2].style!.color, theme.textTheme.bodyMedium!.color);

      /// bold (should be bold)
      expect(styledTextParts[3].text, 'bold');
      expect(styledTextParts[3].style!.fontWeight, FontWeight.bold);

      /// and
      expect(styledTextParts[4].text, ' and ');

      /// italic (should be italic)
      expect(styledTextParts[5].text, 'italic');
      expect(styledTextParts[5].style!.fontStyle, FontStyle.italic);
    });

    testWidgets('default blockquote is an indented block, not a filled box', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '> quoted')));

      final DecoratedBox blockQuoteContainer = tester.widget(
        find.descendant(of: find.byType(MarkdownBody), matching: find.byType(DecoratedBox)).first,
      );
      final BoxDecoration decoration = blockQuoteContainer.decoration as BoxDecoration;

      // A filled background and rounded corners are what turn the quote into a
      // box; the classic blockquote is plain text behind a left rule.
      expect(decoration.color, isNull);
      expect(decoration.borderRadius, isNull);
      final Border border = decoration.border! as Border;
      expect(border.left.width, greaterThan(0));
      expect(border.top, BorderSide.none);
      expect(border.right, BorderSide.none);
      expect(border.bottom, BorderSide.none);

      final Padding padding = tester.widget(
        find.descendant(of: find.byType(DecoratedBox), matching: find.byType(Padding)).first,
      );
      final EdgeInsets resolved = padding.padding.resolve(TextDirection.ltr);
      expect(resolved.left, greaterThan(0));
      expect(resolved.right, 0);
    });

    testWidgets('default blockquote indents its text past the left rule', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'plain paragraph\n\n> quoted paragraph')));

      final double plainLeft = tester.getTopLeft(find.text('plain paragraph')).dx;
      final double quoteLeft = tester.getTopLeft(find.text('quoted paragraph')).dx;
      expect(quoteLeft, greaterThan(plainLeft));
    });

    testWidgets('bold text in blockquote renders with bold font weight', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '> **bold text**')));

      final Text quoteText = tester.widget(find.byType(Text));
      final TextSpan textSpan = quoteText.textSpan! as TextSpan;

      // The bold span is either the root span directly (when it's the only
      // element) or the first child span.
      final TextSpan boldSpan = textSpan.children != null ? textSpan.children!.cast<TextSpan>().first : textSpan;

      expect(boldSpan.text, 'bold text');
      expect(boldSpan.style!.fontWeight, FontWeight.bold);
    });
  });
}
