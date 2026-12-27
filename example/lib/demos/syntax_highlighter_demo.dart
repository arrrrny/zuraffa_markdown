// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../shared/markdown_demo_widget.dart';

// ignore_for_file: public_member_api_docs

const String _data = '''
## Syntax highlighting

Fenced code blocks are handed to the widget's `syntaxHighlighter`, one block
at a time, and inline `code` is left alone.

```dart
// Paint keywords, strings and comments.
final Color accent = const Color(0xFF7C4DFF);
```

```json
{
  "name": "zuraffa_markdown",
  "planned": true
}
```
''';

const String _notes = '''
# Syntax Highlighter Demo
---

## Overview

A code block is rendered by `SyntaxHighlighter.format`, which returns the
`TextSpan` shown in the block. The highlighter only sees the text of `pre`
elements, so inline `code` keeps the ordinary code style.

## Usage

Provide a highlighter to `Markdown` or `MarkdownBody`:

```
Markdown(
  data: _data,
  syntaxHighlighter: PatternSyntaxHighlighter(
    baseStyle: const TextStyle(fontFamily: 'monospace'),
    rules: <SyntaxHighlightRule>[
      SyntaxHighlightRule(pattern: RegExp(r'//.*'), style: commentStyle),
      SyntaxHighlightRule(pattern: RegExp(r"'[^']*'"), style: stringStyle),
      SyntaxHighlightRule(pattern: RegExp(r'\\b(final|const|class)\\b'), style: keywordStyle),
    ],
  ),
);
```

`PatternSyntaxHighlighter` is a convenience implementation: each rule pairs a
pattern with a style, and the earlier rule wins where matches overlap. Put
comments and strings before keywords so a keyword inside a string is not
recolored. A language identifier is not passed to the highlighter yet, so
rules must work across the languages shown.
''';

/// Demonstrates syntax highlighting of fenced code blocks.
class SyntaxHighlighterDemo extends StatelessWidget
    implements MarkdownDemoWidget {
  const SyntaxHighlighterDemo({super.key});

  static const String _title = 'Syntax Highlighter Demo';

  @override
  String get title => SyntaxHighlighterDemo._title;

  @override
  String get description =>
      'An example of coloring fenced code blocks with a PatternSyntaxHighlighter.';

  @override
  Future<String> get data => Future<String>.value(_data);

  @override
  Future<String> get notes => Future<String>.value(_notes);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: data,
      builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const CircularProgressIndicator();
        }
        return Markdown(
          data: snapshot.data!,
          syntaxHighlighter: _demoHighlighter,
        );
      },
    );
  }
}

final SyntaxHighlighter _demoHighlighter = PatternSyntaxHighlighter(
  baseStyle: const TextStyle(fontFamily: 'monospace', fontSize: 13.0),
  rules: <SyntaxHighlightRule>[
    SyntaxHighlightRule(
      pattern: RegExp(r'//.*'),
      style: const TextStyle(color: Color(0xFF6A737D)),
    ),
    SyntaxHighlightRule(
      pattern: RegExp(r'"[^"]*"'),
      style: const TextStyle(color: Color(0xFF032F62)),
    ),
    SyntaxHighlightRule(
      pattern: RegExp(r'\b(final|const|class|true|false)\b'),
      style: const TextStyle(color: Color(0xFFD73A49)),
    ),
    SyntaxHighlightRule(
      pattern: RegExp(r'\b\d+\b'),
      style: const TextStyle(color: Color(0xFF005CC5)),
    ),
  ],
);
