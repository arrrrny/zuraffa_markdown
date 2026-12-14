// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('PatternSyntaxHighlighter', () {
    const Color keywordColor = Color(0xFFFF0000);
    const Color commentColor = Color(0xFF00AA00);
    const TextStyle baseStyle = TextStyle(fontSize: 12.0, color: Color(0xFF000000));

    SyntaxHighlighter buildHighlighter() {
      return PatternSyntaxHighlighter(
        baseStyle: baseStyle,
        rules: <SyntaxHighlightRule>[
          SyntaxHighlightRule(
            pattern: RegExp(r'//.*'),
            style: const TextStyle(color: commentColor),
          ),
          SyntaxHighlightRule(
            pattern: RegExp(r'final|void'),
            style: const TextStyle(color: keywordColor),
          ),
        ],
      );
    }

    test('keeps the source text exactly', () {
      const String source = 'final x = 1; // note';
      expect(buildHighlighter().format(source).toPlainText(), source);
    });

    test('paints each match, merged over the base style', () {
      final TextSpan span = buildHighlighter().format('final x = 1; // note');
      final List<TextSpan> children = span.children!.cast<TextSpan>().toList();

      expect(children.map((TextSpan child) => child.text), <String>['final', ' x = 1; ', '// note']);
      expect(children[0].style!.color, keywordColor);
      expect(children[0].style!.fontSize, 12.0, reason: 'the base style is merged into every match');
      expect(children[2].style!.color, commentColor);
      expect(children[1].style, isNull, reason: 'unmatched text inherits the base style from the parent span');
      expect(span.style, baseStyle);
    });

    test('the earlier rule wins an overlap', () {
      final SyntaxHighlighter highlighter = PatternSyntaxHighlighter(
        rules: <SyntaxHighlightRule>[
          SyntaxHighlightRule(
            pattern: RegExp(r'abcdef'),
            style: const TextStyle(color: Color(0xFF111111)),
          ),
          SyntaxHighlightRule(
            pattern: RegExp(r'cde'),
            style: const TextStyle(color: Color(0xFF222222)),
          ),
        ],
      );

      final TextSpan span = highlighter.format('abcdef');
      final List<TextSpan> children = span.children!.cast<TextSpan>().toList();
      expect(children, hasLength(1));
      expect(children.single.text, 'abcdef');
      expect(children.single.style!.color, const Color(0xFF111111));
    });

    test('a later rule that starts earlier does not steal an earlier rule\'s match', () {
      final SyntaxHighlighter highlighter = PatternSyntaxHighlighter(
        rules: <SyntaxHighlightRule>[
          SyntaxHighlightRule(
            pattern: RegExp(r'world'),
            style: const TextStyle(color: Color(0xFF111111)),
          ),
          SyntaxHighlightRule(
            pattern: RegExp(r'hello world'),
            style: const TextStyle(color: Color(0xFF222222)),
          ),
        ],
      );

      final TextSpan span = highlighter.format('hello world');
      final List<TextSpan> children = span.children!.cast<TextSpan>().toList();
      expect(children.map((TextSpan child) => child.text), <String>['hello ', 'world']);
      expect(children[1].style!.color, const Color(0xFF111111));
    });

    test('a partly overlapping match keeps the text the earlier rule did not claim', () {
      final SyntaxHighlighter highlighter = PatternSyntaxHighlighter(
        rules: <SyntaxHighlightRule>[
          SyntaxHighlightRule(
            pattern: RegExp(r'ab'),
            style: const TextStyle(color: Color(0xFF111111)),
          ),
          SyntaxHighlightRule(
            pattern: RegExp(r'bc'),
            style: const TextStyle(color: Color(0xFF222222)),
          ),
        ],
      );

      final TextSpan span = highlighter.format('abc');
      final List<TextSpan> children = span.children!.cast<TextSpan>().toList();
      expect(children.map((TextSpan child) => child.text), <String>['ab', 'c']);
      expect(children[1].style, isNull, reason: 'the overlapping "bc" rule was dropped whole');
    });

    test('ignores empty matches', () {
      final SyntaxHighlighter highlighter = PatternSyntaxHighlighter(
        rules: <SyntaxHighlightRule>[
          SyntaxHighlightRule(
            pattern: RegExp(r'x*'),
            style: const TextStyle(color: Color(0xFF111111)),
          ),
        ],
      );

      expect(highlighter.format('abc').toPlainText(), 'abc');
    });

    testWidgets('highlights fenced code blocks but not inline code', (WidgetTester tester) async {
      final _RecordingHighlighter highlighter = _RecordingHighlighter();
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(data: '```dart\nvoid main() {}\n```\n\ninline `code`', syntaxHighlighter: highlighter),
        ),
      );

      expect(highlighter.calls, <String>['void main() {}']);
    });
  });
}

class _RecordingHighlighter extends SyntaxHighlighter {
  final List<String> calls = <String>[];

  @override
  TextSpan format(String source) {
    calls.add(source);
    return TextSpan(text: source);
  }
}
