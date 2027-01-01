// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Relaxed emphasis', () {
    // Upstream flutter_markdown_plus#143: the closing `**` is preceded by
    // punctuation and immediately followed by an attached suffix, so
    // CommonMark does not treat it as right-flanking and the markers render
    // literally.
    const String korean = '**"철학적으로 마음이 편해지는 책 5권"**처럼 다시 골라드릴게요.';
    const String japanese = '**「本」**のように';

    /// Flattens [span] into its styled text leaves, resolving inherited styles
    /// the way the render tree does.
    List<(String, TextStyle)> styledLeaves(TextSpan span) {
      final List<(String, TextStyle)> leaves = <(String, TextStyle)>[];
      void visit(InlineSpan node, TextStyle inherited) {
        if (node is! TextSpan) {
          return;
        }
        final TextStyle style = inherited.merge(node.style);
        final String? text = node.text;
        if (text != null && text.isNotEmpty) {
          leaves.add((text, style));
        }
        for (final InlineSpan child in node.children ?? const <InlineSpan>[]) {
          visit(child, style);
        }
      }

      visit(span, const TextStyle());
      return leaves;
    }

    /// The text rendered with (or without) bold weight.
    String styledText(TextSpan span, {required bool bold}) {
      return styledLeaves(span)
          .where((leaf) {
            final FontWeight weight = leaf.$2.fontWeight ?? FontWeight.normal;
            return (weight == FontWeight.bold) == bold;
          })
          .map((leaf) => leaf.$1)
          .join();
    }

    TextSpan renderedSpan(WidgetTester tester) {
      final Text text = tester.widget<Text>(find.byType(Text));
      return text.textSpan! as TextSpan;
    }

    testWidgets('suffix-attached strong emphasis stays literal by default', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: korean)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), korean);
      expect(styledText(span, bold: true), isEmpty);
    });

    testWidgets('Korean particle after a punctuation-closed run renders strong', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: korean, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), '"철학적으로 마음이 편해지는 책 5권"처럼 다시 골라드릴게요.');
      expect(styledText(span, bold: true), '"철학적으로 마음이 편해지는 책 5권"');
      expect(styledText(span, bold: false), contains('처럼 다시 골라드릴게요.'));
    });

    testWidgets('Japanese suffix after a punctuation-closed run renders strong', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: japanese, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), '「本」のように');
      expect(styledText(span, bold: true), '「本」');
      expect(styledText(span, bold: false), 'のように');
    });

    testWidgets('a prefixed run is relaxed at its real offset', (WidgetTester tester) async {
      // Regression: Match.end is already absolute, so the relaxation must not
      // add the run's start offset again.
      const String data = '앞 **"본"**처럼';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), '앞 "본"처럼');
      expect(styledText(span, bold: true), '"본"');
      expect(styledText(span, bold: false), contains('처럼'));
    });

    testWidgets('an opener that cannot open is not relaxed', (WidgetTester tester) async {
      // `a**"b"**c`: the opener is preceded by a letter and followed by
      // punctuation, so it is not left-flanking. `a**b"**c`: an intraword
      // opener, which strong emphasis never allows.
      for (final String data in <String>['a**"b"**c', 'a**b"**c']) {
        await tester.pumpWidget(boilerplate(MarkdownBody(data: data, relaxedEmphasis: true)));

        final TextSpan span = renderedSpan(tester);
        expect(span.toPlainText(), data);
        expect(styledText(span, bold: true), isEmpty);
      }
    });

    testWidgets('toggling relaxedEmphasis re-parses the document', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: korean)));
      expect(styledText(renderedSpan(tester), bold: true), isEmpty);

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: korean, relaxedEmphasis: true)));
      expect(styledText(renderedSpan(tester), bold: true), '"철학적으로 마음이 편해지는 책 5권"');

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: korean)));
      expect(styledText(renderedSpan(tester), bold: true), isEmpty);
    });

    testWidgets('a punctuation-followed run keeps its default rendering', (WidgetTester tester) async {
      // A comma after the closing run already makes it right-flanking, so both
      // modes must render the same strong text.
      const String data = '**"가볍게 읽히는 책 5권"**, 그리고';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final TextSpan expected = renderedSpan(tester);
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));
      final TextSpan actual = renderedSpan(tester);

      expect(actual.toPlainText(), expected.toPlainText());
      expect(styledText(actual, bold: true), styledText(expected, bold: true));
    });

    testWidgets('an already-valid intraword run is unchanged', (WidgetTester tester) async {
      const String data = '**foo**bar';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), 'foobar');
      expect(styledText(span, bold: true), 'foo');
      expect(styledText(span, bold: false), 'bar');
    });

    testWidgets('code spans keep their asterisks', (WidgetTester tester) async {
      const String data = '`**"본"**처럼`';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), '**"본"**처럼');
      expect(styledText(span, bold: true), isEmpty);
    });

    testWidgets('the four-asterisk run fix still applies', (WidgetTester tester) async {
      const String data = '**Ajamila das****:** I remember';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), 'Ajamila das: I remember');
      expect(styledText(span, bold: true), 'Ajamila das:');
    });

    testWidgets('an escaped opening delimiter is not relaxed', (WidgetTester tester) async {
      const String data = r'\**"본"**처럼';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));
      final String expected = renderedSpan(tester).toPlainText();

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));
      expect(renderedSpan(tester).toPlainText(), expected);
    });

    testWidgets('an escaped backslash does not protect the opener', (WidgetTester tester) async {
      // Regression: `_relaxes` checked only the single char before the opener.
      // `\\` is an escaped backslash, so the opener after it is unescaped and
      // must relax; only an ODD backslash run protects it.
      const String data = r'\\**"본"**처럼';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), r'\"본"처럼');
      expect(styledText(span, bold: true), '"본"');
    });

    testWidgets('an odd backslash run still protects the opener', (WidgetTester tester) async {
      // Negative control: three backslashes before the opener is an odd run,
      // so the opener stays escaped and literal.
      const String data = r'\\\**"본"**처럼';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), r'\**"본"**처럼');
      expect(styledText(span, bold: true), isEmpty);
    });

    testWidgets('a non-BMP character after the run is not surrogate-split', (WidgetTester tester) async {
      // Regression: the closer lookahead sliced one UTF-16 code unit, cutting
      // U+20BB7's surrogate pair.
      const String data = '**"책"**𠮷';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), '"책"𠮷');
      expect(styledText(span, bold: true), '"책"');
      expect(styledText(span, bold: false), '𠮷');
    });

    testWidgets('a whitespace-first run is not relaxed', (WidgetTester tester) async {
      const String data = '** "본"**처럼';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, relaxedEmphasis: true)));

      final TextSpan span = renderedSpan(tester);
      expect(span.toPlainText(), data);
      expect(styledText(span, bold: true), isEmpty);
    });
  });
}
