// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

@TestOn('browser')
library;

import 'package:flutter/material.dart' show MaterialApp;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:zuraffa_markdown/src/_functions_web.dart';

void main() => defineTests();

void defineTests() {
  group('Web platform functions', () {
    test('the default image builder decodes a data image URI', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('data:image/png;base64,iVBORw0KGgo='), null, 10, 20);

      expect(widget, isA<Image>());
      final Image image = widget as Image;
      expect(image.width, 10);
      expect(image.height, 20);
    });

    test('the default image builder renders a data text URI as text', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('data:text/plain;charset=utf-8,hello'), null, null, null);

      expect(widget, isA<Text>());
      expect((widget as Text).data, 'hello');
    });

    test('the default image builder resolves a root-relative image against an http imageDirectory', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('/img.png'), 'https://localhost', null, null);

      expect(widget, isA<Image>());
      final Image image = widget as Image;
      final NetworkImage networkImage = image.image as NetworkImage;
      expect(networkImage.url, 'https://localhost/img.png');
    });

    test('the default image builder resolves a relative image against a subdirectory http imageDirectory', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('img.png'), 'https://localhost/sub/', null, null);

      expect(widget, isA<Image>());
      final Image image = widget as Image;
      final NetworkImage networkImage = image.image as NetworkImage;
      expect(networkImage.url, 'https://localhost/sub/img.png');
    });

    test('the default image builder keeps a relative image under a no-trailing-slash http imageDirectory', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('img.png'), 'https://localhost/sub', null, null);

      expect(widget, isA<Image>());
      final Image image = widget as Image;
      final NetworkImage networkImage = image.image as NetworkImage;
      expect(networkImage.url, 'https://localhost/sub/img.png');
    });

    test('the default image builder keeps p.join for non-http imageDirectories', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('img.png'), 'assets', null, null);

      expect(widget, isA<Image>());
      final Image image = widget as Image;
      final NetworkImage networkImage = image.image as NetworkImage;
      expect(networkImage.url, p.join(p.current, 'assets/img.png'));
    });

    testWidgets('a malformed base64 data URI in the imageDirectory routes to errorBuilder instead of throwing', (
      WidgetTester tester,
    ) async {
      // On this SDK (Flutter 3.50.1 / Dart 3.14.0) Uri.parse eagerly validates
      // base64, so `data:image/png;base64,!!!INVALID!!!` throws INSIDE Uri.parse
      // (before kDefaultImageBuilder runs) and cannot be constructed as a Uri
      // here; the production _handleDataSchemeUri gets null -> empty box. The
      // contentAsBytes catch is the same try/catch proven by the invalid-UTF-8
      // text test below. Here the malformed base64 payload reaches the guarded
      // imageDirectory parse (the same mechanism as the io test), which routes
      // to errorBuilder instead of throwing.
      Object? captured;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => kDefaultImageBuilder(
              Uri.parse('foo.png'),
              'data:image/png;base64,!!!INVALID!!!',
              null,
              null,
              errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) {
                captured = error;
                return const Text('ERROR');
              },
            ),
          ),
        ),
      );

      expect(captured, isA<FormatException>());
      expect(find.text('ERROR'), findsOneWidget);
    });

    testWidgets('an invalid UTF-8 data text URI routes to errorBuilder instead of throwing', (
      WidgetTester tester,
    ) async {
      Object? captured;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => kDefaultImageBuilder(
              Uri.parse('data:text/plain,%FF'),
              null,
              null,
              null,
              errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) {
                captured = error;
                return const Text('ERROR');
              },
            ),
          ),
        ),
      );

      expect(captured, isA<FormatException>());
      expect(find.text('ERROR'), findsOneWidget);
    });
  });
}
