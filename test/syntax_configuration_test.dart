// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Syntax configuration', () {
    testWidgets('changing extensionSet re-parses the document', (WidgetTester tester) async {
      Widget build(md.ExtensionSet extensionSet) => boilerplate(
        MarkdownBody(
          data: '- [x] Item',
          extensionSet: extensionSet,
          checkboxBuilder: (bool checked) => Text('checkbox:$checked'),
        ),
      );

      await tester.pumpWidget(build(md.ExtensionSet.gitHubFlavored));
      expect(find.text('checkbox:true'), findsOneWidget);

      await tester.pumpWidget(build(md.ExtensionSet.none));
      expect(
        find.text('checkbox:true'),
        findsNothing,
        reason: 'the swapped-out extension set must be used for the next parse',
      );
    });

    testWidgets('changing inlineSyntaxes re-parses the document', (WidgetTester tester) async {
      Widget build(List<md.InlineSyntax> syntaxes) => boilerplate(
        MarkdownBody(
          data: 'H_2O',
          extensionSet: md.ExtensionSet.none,
          inlineSyntaxes: syntaxes,
          builders: <String, MarkdownElementBuilder>{'sub': _SubscriptBuilder()},
        ),
      );

      await tester.pumpWidget(build(<md.InlineSyntax>[_SubscriptSyntax()]));
      expect(find.text('subscript'), findsOneWidget);

      await tester.pumpWidget(build(<md.InlineSyntax>[]));
      expect(find.text('subscript'), findsNothing, reason: 'a removed inline syntax must not survive the rebuild');
    });

    testWidgets('changing blockSyntaxes re-parses the document', (WidgetTester tester) async {
      Widget build(List<md.BlockSyntax> syntaxes) => boilerplate(
        MarkdownBody(
          data: '::note',
          blockSyntaxes: syntaxes,
          builders: <String, MarkdownElementBuilder>{'note': _NoteBuilder()},
        ),
      );

      await tester.pumpWidget(build(<md.BlockSyntax>[_NoteSyntax()]));
      expect(find.text('note widget'), findsOneWidget);

      await tester.pumpWidget(build(<md.BlockSyntax>[]));
      expect(find.text('note widget'), findsNothing, reason: 'a removed block syntax must not survive the rebuild');
    });

    testWidgets('parsing does not mutate a supplied extension set', (WidgetTester tester) async {
      final md.ExtensionSet extensionSet = md.ExtensionSet(
        md.ExtensionSet.gitHubFlavored.blockSyntaxes,
        <md.InlineSyntax>[md.EmojiSyntax()],
      );
      final List<md.BlockSyntax> blockBefore = List<md.BlockSyntax>.of(extensionSet.blockSyntaxes);
      final List<md.InlineSyntax> inlineBefore = List<md.InlineSyntax>.of(extensionSet.inlineSyntaxes);

      await tester.pumpWidget(boilerplate(MarkdownBody(data: '- [x] Item', extensionSet: extensionSet)));
      await tester.pumpWidget(boilerplate(MarkdownBody(data: '- [ ] Another item', extensionSet: extensionSet)));

      expect(extensionSet.blockSyntaxes, blockBefore);
      expect(extensionSet.inlineSyntaxes, inlineBefore);
    });

    testWidgets('the static GitHub extension set does not accumulate syntaxes', (WidgetTester tester) async {
      final List<md.BlockSyntax> blockBefore = List<md.BlockSyntax>.of(md.ExtensionSet.gitHubFlavored.blockSyntaxes);
      final List<md.InlineSyntax> inlineBefore = List<md.InlineSyntax>.of(
        md.ExtensionSet.gitHubFlavored.inlineSyntaxes,
      );

      for (int i = 0; i < 3; i++) {
        await tester.pumpWidget(boilerplate(MarkdownBody(data: '- [x] Item $i')));
      }

      expect(md.ExtensionSet.gitHubFlavored.blockSyntaxes, blockBefore);
      expect(md.ExtensionSet.gitHubFlavored.inlineSyntaxes, inlineBefore);
    });
  });
}

/// Matches `H_2O` and emits a `sub` element for the subscript builder.
class _SubscriptSyntax extends md.InlineSyntax {
  _SubscriptSyntax() : super(r'H_2O');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element.text('sub', '2'));
    return true;
  }
}

class _SubscriptBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) => const Text('subscript');
}

/// Matches a `::note` line and emits a `note` element for the note builder.
class _NoteSyntax extends md.BlockSyntax {
  static final RegExp _pattern = RegExp(r'^::note$');

  @override
  RegExp get pattern => _pattern;

  @override
  md.Node? parse(md.BlockParser parser) {
    parser.advance();
    return md.Element.text('note', 'note content');
  }
}

class _NoteBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) => const Text('note widget');
}
