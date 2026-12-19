// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Markdown widget', () {
    testWidgets('MarkdownBody renders the markdown text', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'hello *world*')));

      expectTextStrings(tester.allWidgets, <String>['hello world']);
    });

    testWidgets('a fenced code block uses the supplied SyntaxHighlighter', (WidgetTester tester) async {
      final _RecordingHighlighter highlighter = _RecordingHighlighter();
      await tester.pumpWidget(boilerplate(MarkdownBody(data: '```\ncode\n```', syntaxHighlighter: highlighter)));

      expect(highlighter.sources, isNotEmpty);
      expect(highlighter.sources.single, contains('code'));
    });
  });
}

class _RecordingHighlighter extends SyntaxHighlighter {
  final List<String> sources = <String>[];

  @override
  TextSpan format(String source) {
    sources.add(source);
    return TextSpan(text: source);
  }
}
