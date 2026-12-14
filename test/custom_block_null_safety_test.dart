// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// Regression test for issue #53 (imported from upstream
// flutter_markdown_plus#93 / flutter/flutter#85363): a custom BlockSyntax that
// returns an element handled by a MarkdownElementBuilder must not crash with
// "Null check operator used on a null value".

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

class TestBlock extends md.BlockSyntax {
  TestBlock(this.pattern);

  @override
  final RegExp pattern;

  @override
  md.Node? parse(md.BlockParser parser) {
    parser.advance();
    return md.Element(TestMarkdownElementBuilder.id, []);
  }
}

class TestMarkdownElementBuilder extends MarkdownElementBuilder {
  static const String id = 'aCustomElement';

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: const BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(6)), color: Colors.black),
      padding: const EdgeInsets.all(5.0),
      child: const Text(
        'Example',
        style: TextStyle(color: Colors.white),
        textAlign: TextAlign.center,
      ),
    );
  }
}

void defineTests() {
  group('issue #53 null safety', () {
    testWidgets('the #93 sample (custom tag at the root) does not throw', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Markdown(
            selectable: true,
            data: '''
# Just to showcase the bug

<testTag />
''',
            extensionSet: md.ExtensionSet(md.ExtensionSet.gitHubFlavored.blockSyntaxes, [
              md.EmojiSyntax(),
              ...md.ExtensionSet.gitHubFlavored.inlineSyntaxes,
            ]),
            builders: {TestMarkdownElementBuilder.id: TestMarkdownElementBuilder()},
            blockSyntaxes: [TestBlock(RegExp(r'<testTag([^>]*)/>'))],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Example'), findsOneWidget);
    });
  });
}

void main() => defineTests();
