// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// Tests for issue #47 (imported from flutter_markdown_plus#87 /
// flutter/flutter#96608): parse Markdown inside a custom BlockSyntax.
//
// A custom block syntax owns its body lines. It can parse them as Markdown by
// feeding them back through the public `markdown` API
// (`BlockParser(lines, parser.document).parseLines()`), which is bounded by
// the package's own recursion cap. These tests pin that the parsed body is
// rendered, including when the block's custom builder wraps it.

import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

/// A fenced custom block whose body is ordinary Markdown:
///
/// ```
/// ::: warning
/// Hello **bold** world
///
/// - one
/// - two
/// :::
/// ```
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
    // Parse the body with the surrounding document's syntax configuration.
    // `BlockParser.parseLines` is bounded by the markdown package (max
    // depth 128), so a body that repeats the block syntax cannot recurse
    // without limit.
    final List<md.Node> children = md.BlockParser(lines, parser.document).parseLines(parentSyntax: this);
    return md.Element('warning', children);
  }
}

/// Wraps the warning body in a decorated container. The body's widgets must be
/// available to the builder so the custom chrome and the parsed Markdown can
/// be rendered together.
class WarningBuilder extends MarkdownElementBuilder {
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
    return ColoredBox(
      color: Colors.orange,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[const Text('WARNING'), ?child]),
    );
  }
}

/// Records the child widget the new hook receives, without altering it.
class ChildRecordingBuilder extends MarkdownElementBuilder {
  bool called = false;
  Widget? child;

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
    called = true;
    this.child = child;
    return child;
  }
}

void defineTests() {
  group('issue #47 Markdown inside a custom BlockSyntax', () {
    testWidgets('a custom block builder wraps the parsed Markdown body', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: '::: warning\nHello **bold** world\n\n- one\n- two\n:::\n',
            extensionSet: md.ExtensionSet.none,
            blockSyntaxes: <md.BlockSyntax>[WarningBlockSyntax()],
            builders: <String, MarkdownElementBuilder>{'warning': WarningBuilder()},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('WARNING'), findsOneWidget);

      final Iterable<String> rendered = tester.allWidgets.whereType<RichText>().map(
        (RichText widget) => widget.text.toPlainText(),
      );
      expect(rendered, contains('Hello bold world'));
      expect(rendered, contains('one'));
      expect(rendered, contains('two'));
    });

    testWidgets('a blank block body reaches the builder as a null child', (WidgetTester tester) async {
      final ChildRecordingBuilder builder = ChildRecordingBuilder();
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: '::: warning\n\n:::\n',
            extensionSet: md.ExtensionSet.none,
            blockSyntaxes: <md.BlockSyntax>[WarningBlockSyntax()],
            builders: <String, MarkdownElementBuilder>{'warning': builder},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(builder.called, isTrue);
      expect(builder.child, isNull);
    });

    testWidgets('self-nesting is bounded by the markdown parser', (WidgetTester tester) async {
      final String data = <String>[
        ...List<String>.filled(200, '::: warning\n'),
        'body\n',
        ...List<String>.filled(200, ':::\n'),
      ].join();
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: data,
            extensionSet: md.ExtensionSet.none,
            blockSyntaxes: <md.BlockSyntax>[WarningBlockSyntax()],
            builders: <String, MarkdownElementBuilder>{'warning': WarningBuilder()},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}

void main() => defineTests();
