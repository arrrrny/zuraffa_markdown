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

  group('MarkdownBuilder media hooks', () {
    testWidgets('videoBuilder replaces a video link with its widget', (WidgetTester tester) async {
      final List<Uri> seen = <Uri>[];
      const Key videoKey = ValueKey<String>('video');
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[clip](https://example.com/clip.mp4 "a title")',
            videoBuilder: (Uri uri, String? title, String? alt) {
              seen.add(uri);
              expect(title, 'a title');
              expect(alt, 'clip');
              return const SizedBox(key: videoKey);
            },
          ),
        ),
      );

      expect(seen, <Uri>[Uri.parse('https://example.com/clip.mp4')]);
      expect(find.byKey(videoKey), findsOneWidget);
    });

    testWidgets('videoBuilder receives the alt text of a video image', (WidgetTester tester) async {
      final List<Uri> seen = <Uri>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '![alt](https://example.com/clip.webm)',
            videoBuilder: (Uri uri, String? title, String? alt) {
              seen.add(uri);
              expect(alt, 'alt');
              return const SizedBox();
            },
          ),
        ),
      );

      expect(seen, <Uri>[Uri.parse('https://example.com/clip.webm')]);
    });

    testWidgets('an image inside a video link builds one video, not two', (WidgetTester tester) async {
      int videos = 0;
      int images = 0;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[![alt](https://example.com/clip.mp4)](https://example.com/clip.mp4)',
            imageBuilder: (Uri uri, String? title, String? alt) {
              images += 1;
              return const SizedBox(width: 1, height: 1);
            },
            videoBuilder: (Uri uri, String? title, String? alt) {
              videos += 1;
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(videos, 1);
      expect(images, 1);
    });

    testWidgets('checkboxBuilder receives the checked state of task items', (WidgetTester tester) async {
      final List<bool> states = <bool>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- [ ] todo\n- [x] done',
            checkboxBuilder: (bool value) {
              states.add(value);
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(states, <bool>[false, true]);
    });
  });
}
