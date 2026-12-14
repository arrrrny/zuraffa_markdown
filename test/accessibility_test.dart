// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

typedef _Stop = ({String label, String value});

void main() => defineTests();

void defineTests() {
  group('List accessibility semantics', () {
    /// Every semantics node's announcement from [root], in traversal order.
    /// Label and value stay paired per node so assertions can reason about
    /// the tree's shape, not a flattened bag of strings.
    List<_Stop> announcedStops(SemanticsNode root) {
      final List<_Stop> stops = <_Stop>[];
      void visit(SemanticsNode node) {
        if (node.label.isNotEmpty || node.value.isNotEmpty) {
          stops.add((label: node.label, value: node.value));
        }
        node.visitChildren((SemanticsNode child) {
          visit(child);
          return true;
        });
      }

      visit(root);
      return stops;
    }

    SemanticsNode semanticsRoot(WidgetTester tester) => tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!;

    /// Pumps [body] with semantics enabled and hands the announced stops to
    /// [verify], always disposing the semantics handle.
    Future<void> withSemantics(WidgetTester tester, Widget body, void Function(List<_Stop> stops) verify) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(boilerplate(body));
        verify(announcedStops(semanticsRoot(tester)));
      } finally {
        handle.dispose();
      }
    }

    /// The one stop that announces [text], failing when it is announced zero
    /// times or more than once.
    _Stop singleStopFor(List<_Stop> stops, String text) {
      final List<_Stop> matches = stops
          .where((_Stop stop) => stop.label.contains(text) || stop.value.contains(text))
          .toList();
      expect(matches, hasLength(1), reason: '"$text" should be announced by exactly one stop, got $matches');
      return matches.single;
    }

    /// No node announces [marker] on its own, i.e. a marker-only stop.
    void expectNoStandaloneMarker(List<_Stop> stops, String marker) {
      expect(
        stops.where((_Stop stop) => stop.label.trim() == marker && stop.value.isEmpty),
        isEmpty,
        reason: 'the marker "$marker" should not be its own stop',
      );
    }

    testWidgets('unordered bullet marker is not announced as its own element', (WidgetTester tester) async {
      await withSemantics(tester, const MarkdownBody(data: '* this is a test'), (List<_Stop> stops) {
        expectNoStandaloneMarker(stops, '•');
        expect(singleStopFor(stops, 'this is a test').label.trim(), 'this is a test');
      });
    });

    testWidgets('ordered list ordinal is merged into the item stop', (WidgetTester tester) async {
      await withSemantics(tester, const MarkdownBody(data: '1. first'), (List<_Stop> stops) {
        expectNoStandaloneMarker(stops, '1.');
        final _Stop stop = singleStopFor(stops, 'first');
        expect('${stop.label} ${stop.value}', contains('1.'));
      });
    });

    testWidgets('selectable unordered bullet marker is not announced as its own element', (WidgetTester tester) async {
      await withSemantics(tester, const MarkdownBody(data: '* this is a test', selectable: true), (List<_Stop> stops) {
        expectNoStandaloneMarker(stops, '•');
        singleStopFor(stops, 'this is a test');
      });
    });

    testWidgets('selectable ordered list ordinal is merged into the item stop', (WidgetTester tester) async {
      await withSemantics(tester, const MarkdownBody(data: '1. first', selectable: true), (List<_Stop> stops) {
        expectNoStandaloneMarker(stops, '1.');
        final _Stop stop = singleStopFor(stops, 'first');
        expect('${stop.label} ${stop.value}', contains('1.'));
      });
    });

    testWidgets('custom bullet builder keeps its own semantics', (WidgetTester tester) async {
      await withSemantics(
        tester,
        MarkdownBody(
          data: '* this is a test',
          bulletBuilder: (MarkdownBulletParameters parameters) => const Text('custom bullet'),
        ),
        (List<_Stop> stops) {
          singleStopFor(stops, 'custom bullet');
          singleStopFor(stops, 'this is a test');
        },
      );
    });
  });
}
