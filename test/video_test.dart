// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

Widget _videoBuilder(Uri uri, String? title, String? alt) => Text('video:$uri|${title ?? ''}|${alt ?? ''}');

Widget _imageBuilder(Uri uri, String? title, String? alt) => Text('image:$uri');

void main() => defineTests();

void defineTests() {
  group('Video', () {
    testWidgets('renders a link to a video through videoBuilder', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          const Markdown(
            data: '[watch the clip](https://example.com/media/clip.mp4 "demo")',
            videoBuilder: _videoBuilder,
          ),
        ),
      );

      expect(find.text('video:https://example.com/media/clip.mp4|demo|watch the clip'), findsOneWidget);
    });

    testWidgets('renders an image whose source is a video through videoBuilder', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          const Markdown(data: '![poster](https://example.com/media/clip.webm "demo")', videoBuilder: _videoBuilder),
        ),
      );

      expect(find.text('video:https://example.com/media/clip.webm|demo|poster'), findsOneWidget);
    });

    testWidgets('recognizes the extension case-insensitively and ignores the query string', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        boilerplate(
          const Markdown(data: '[clip](https://example.com/media/CLIP.MOV?raw=1)', videoBuilder: _videoBuilder),
        ),
      );

      expect(find.text('video:https://example.com/media/CLIP.MOV?raw=1||clip'), findsOneWidget);
    });

    testWidgets('keeps a video link as a normal link without videoBuilder', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Markdown(data: '[watch](https://example.com/media/clip.mp4)')));

      expect(find.text('watch'), findsOneWidget);
    });

    testWidgets('leaves non-video links to the normal link renderer', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(const Markdown(data: '[page](https://example.com/page.html)', videoBuilder: _videoBuilder)),
      );

      expect(find.text('page'), findsOneWidget);
      expect(find.textContaining('video:'), findsNothing);
    });

    testWidgets('leaves non-video images to imageBuilder', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          const Markdown(
            data: '![pic](https://example.com/pic.png)',
            imageBuilder: _imageBuilder,
            videoBuilder: _videoBuilder,
          ),
        ),
      );

      expect(find.text('image:https://example.com/pic.png'), findsOneWidget);
      expect(find.textContaining('video:'), findsNothing);
    });
    testWidgets('keeps the media fragment of a video image', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          const Markdown(data: '![poster](https://example.com/media/clip.mp4#t=10)', videoBuilder: _videoBuilder),
        ),
      );

      expect(find.text('video:https://example.com/media/clip.mp4#t=10||poster'), findsOneWidget);
    });

    testWidgets('prefers videoBuilder over imageBuilder for a video source', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          const Markdown(
            data: '![poster](https://example.com/media/clip.mp4)',
            imageBuilder: _imageBuilder,
            videoBuilder: _videoBuilder,
          ),
        ),
      );

      expect(find.text('video:https://example.com/media/clip.mp4||poster'), findsOneWidget);
      expect(find.textContaining('image:'), findsNothing);
    });

    testWidgets('a video link does not fire onTapLink', (WidgetTester tester) async {
      String? tappedHref;
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: '[watch](https://example.com/media/clip.mp4)',
            videoBuilder: _videoBuilder,
            onTapLink: (String text, String? href, String title) => tappedHref = href,
          ),
        ),
      );

      await tester.tap(find.text('video:https://example.com/media/clip.mp4||watch'));
      expect(tappedHref, isNull);
    });

    testWidgets('nested video media builds the video widget once', (WidgetTester tester) async {
      final List<Uri> calls = <Uri>[];
      Widget countingVideoBuilder(Uri uri, String? title, String? alt) {
        calls.add(uri);
        return Text('video:$uri');
      }

      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: '[![poster](https://example.com/media/clip.webm)](https://example.com/media/clip.mp4)',
            imageBuilder: _imageBuilder,
            videoBuilder: countingVideoBuilder,
          ),
        ),
      );

      expect(find.text('video:https://example.com/media/clip.mp4'), findsOneWidget);
      expect(calls, <Uri>[Uri.parse('https://example.com/media/clip.mp4')]);
    });
  });
}
