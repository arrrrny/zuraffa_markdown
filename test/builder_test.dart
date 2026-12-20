// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('MarkdownBuilder tables', () {
    testWidgets('builds one TableRow per markdown row, each with its cells', (WidgetTester tester) async {
      const String data = '|H1|H2|\n|---|---|\n|a|b|\n|c|d|';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Table table = tester.widget<Table>(find.byType(Table));
      expect(table.children, hasLength(3));
      for (final TableRow row in table.children) {
        expect(row.children, hasLength(2));
      }
    });

    testWidgets('rows keep the header and alternating body decorations', (WidgetTester tester) async {
      const String data = '|H1|H2|\n|---|---|\n|a|b|\n|c|d|';
      const BoxDecoration head = BoxDecoration(color: Color(0xFF112233));
      const BoxDecoration body = BoxDecoration(color: Color(0xFF445566));
      final MarkdownStyleSheet sheet = MarkdownStyleSheet(tableHeadCellsDecoration: head, tableCellsDecoration: body);
      await tester.pumpWidget(boilerplate(MarkdownBody(data: data, styleSheet: sheet)));

      final Table table = tester.widget<Table>(find.byType(Table));
      expect(table.children[0].decoration, head);
      expect(table.children[1].decoration, isNull);
      expect(table.children[2].decoration, body);
    });
  });
}
