// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('List accessibility semantics', () {
    /// Every label and value a screen reader can reach from [root], in
    /// traversal order.
    List<String> announcedTexts(SemanticsNode root) {
      final List<String> texts = <String>[];
      void visit(SemanticsNode node) {
        if (node.label.isNotEmpty) texts.add(node.label);
        if (node.value.isNotEmpty) texts.add(node.value);
        node.visitChildren((SemanticsNode child) {
          visit(child);
          return true;
        });
      }

      visit(root);
      return texts;
    }

    SemanticsNode semanticsRoot(WidgetTester tester) => tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!;

    /// Pumps [body] with semantics enabled and hands the announced texts to
    /// [verify], always disposing the semantics handle.
    Future<void> withSemantics(WidgetTester tester, Widget body, void Function(List<String> texts) verify) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(boilerplate(body));
        verify(announcedTexts(semanticsRoot(tester)));
      } finally {
        handle.dispose();
      }
    }

    testWidgets('unordered bullet marker is not announced as its own element', (WidgetTester tester) async {
      await withSemantics(tester, const MarkdownBody(data: '* this is a test'), (List<String> texts) {
        expect(texts, isNot(contains('•')));
        expect(texts, contains('this is a test'));
      });
    });

    testWidgets('ordered list number is not announced as its own element', (WidgetTester tester) async {
      await withSemantics(tester, const MarkdownBody(data: '1. first'), (List<String> texts) {
        expect(texts, isNot(contains('1.')));
        expect(texts, contains('first'));
      });
    });

    testWidgets('selectable unordered bullet marker is not announced as its own element', (WidgetTester tester) async {
      await withSemantics(tester, const MarkdownBody(data: '* this is a test', selectable: true), (List<String> texts) {
        expect(texts, isNot(contains('•')));
        expect(texts, contains('this is a test'));
      });
    });

    testWidgets('custom bullet builder keeps its own semantics', (WidgetTester tester) async {
      await withSemantics(
        tester,
        MarkdownBody(
          data: '* this is a test',
          bulletBuilder: (MarkdownBulletParameters parameters) => const Text('custom bullet'),
        ),
        (List<String> texts) {
          expect(texts, contains('custom bullet'));
          expect(texts, contains('this is a test'));
        },
      );
    });
  });
}
