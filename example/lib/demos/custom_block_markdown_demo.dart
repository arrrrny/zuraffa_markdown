// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// ignore_for_file: public_member_api_docs

import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../shared/markdown_demo_widget.dart';

/// Markdown source showing a fenced custom block whose body is Markdown.
const String _data = '''
::: warning
This body is **parsed as Markdown**:

- emphasis and lists work
- so do `code spans`
:::

A regular paragraph after the block.
''';

const String _notes = '''
# Markdown inside a custom block syntax

A custom [BlockSyntax] owns the lines it consumes. To render its body as
Markdown, feed those lines back through the parser with
`BlockParser(lines, parser.document).parseLines()` and keep the returned
nodes as the element's children.

The `markdown` package bounds that recursion (a nested parse stops at its
maximum depth), so a body that repeats the block syntax cannot recurse
without limit.

To wrap the parsed body in custom chrome, a [MarkdownElementBuilder]
overrides `visitElementAfterWithContextAndChild`, which receives the widget
built for the body's children alongside the element.
''';

/// Demonstrates parsing Markdown inside a custom [md.BlockSyntax].
class CustomBlockMarkdownDemo extends StatelessWidget
    implements MarkdownDemoWidget {
  const CustomBlockMarkdownDemo({super.key});

  static const String _title = 'Custom Block Markdown Demo';

  @override
  String get title => CustomBlockMarkdownDemo._title;

  @override
  String get description =>
      'An example of a custom block syntax that parses its body as Markdown '
      'and a builder that wraps the rendered body.';

  @override
  Future<String> get data => Future<String>.value(_data);

  @override
  Future<String> get notes => Future<String>.value(_notes);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: data,
      builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return Markdown(
            data: snapshot.data!,
            blockSyntaxes: <md.BlockSyntax>[WarningBlockSyntax()],
            builders: <String, MarkdownElementBuilder>{
              'warning': WarningBlockBuilder(),
            },
          );
        } else {
          return const CircularProgressIndicator();
        }
      },
    );
  }
}

/// A fenced block: `::: warning` opens it, a bare `:::` closes it.
///
/// The body lines are parsed with the surrounding document's syntax
/// configuration, so any Markdown the document supports works inside the
/// block.
class WarningBlockSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^::: warning\s*$');

  @override
  md.Node? parse(md.BlockParser parser) {
    parser.advance();
    final List<md.Line> lines = <md.Line>[];
    while (!parser.isDone && parser.current.content.trim() != ':::') {
      lines.add(parser.current);
      parser.advance();
    }
    if (!parser.isDone) {
      parser.advance();
    }
    final List<md.Node> children = md.BlockParser(
      lines,
      parser.document,
    ).parseLines(parentSyntax: this);
    return md.Element('warning', children);
  }
}

/// Renders the warning chrome around the Markdown parsed inside the block.
class WarningBlockBuilder extends MarkdownElementBuilder {
  @override
  bool isBlockElement() => true;

  @override
  Widget? visitElementAfterWithContextAndChild(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
    Widget? child,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        border: Border(left: BorderSide(color: Colors.orange, width: 4)),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'WARNING',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.orange,
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}
