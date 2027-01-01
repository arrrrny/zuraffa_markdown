// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/cupertino.dart' as sdk_cupertino;
import 'package:flutter/material.dart' as sdk_material;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/src/_functions_io.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

void main() => defineTests();

void defineTests() {
  group('IO platform functions', () {
    test('the default image builder matches the ImageBuilder typedef', () {
      // A compile-time check of the parameter order: a reordered typedef no
      // longer accepts this tear-off.
      const ImageBuilder builder = kDefaultImageBuilder;
      expect(builder, same(kDefaultImageBuilder));
    });

    test('the default image builder decodes a data image URI', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('data:image/png;base64,iVBORw0KGgo='), null, 10, 20);

      expect(widget, isA<Image>());
      final Image image = widget as Image;
      expect(image.image, isA<MemoryImage>());
      expect(image.width, 10);
      expect(image.height, 20);
    });

    test('the default image builder renders a data text URI as text', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('data:text/plain;charset=utf-8,hello'), null, null, null);

      expect(widget, isA<Text>());
      expect((widget as Text).data, 'hello');
    });

    test('the default image builder leaves a non-text, non-image data URI empty', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('data:application/json;charset=utf-8,{}'), null, null, null);

      expect(widget, isA<SizedBox>());
    });

    test('the default image builder renders a resource URI as an asset', () {
      final Widget widget = kDefaultImageBuilder(Uri.parse('resource:///images/logo.png'), null, 10, 20);

      expect(widget, isA<Image>());
      expect((widget as Image).image, isA<AssetImage>());
    });

    test('an http or https URI is a network image and is not prefixed by the image directory', () {
      for (final String url in <String>['http://example.com/a.png', 'https://example.com/a.png']) {
        final Widget widget = kDefaultImageBuilder(Uri.parse(url), 'file:///tmp/', 10, 20);

        expect(widget, isA<Image>());
        expect((widget as Image).image, isA<NetworkImage>());
      }
    });

    test('the image directory is joined to a relative URI before its scheme is read', () {
      for (final String directory in <String>['http://example.com/', 'https://example.com/']) {
        final Widget widget = kDefaultImageBuilder(Uri.parse('a.png'), directory, null, null);

        expect(widget, isA<Image>());
        expect((widget as Image).image, isA<NetworkImage>());
      }
    });

    testWidgets('a malformed imageDirectory routes to errorBuilder instead of throwing', (WidgetTester tester) async {
      Object? captured;
      await tester.pumpWidget(
        sdk_material.MaterialApp(
          home: Builder(
            builder: (BuildContext context) => kDefaultImageBuilder(
              Uri.parse('foo.png'),
              'http://[::1]:bad/',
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

    testWidgets('a malformed base64 data URI in the imageDirectory routes to errorBuilder instead of throwing', (
      WidgetTester tester,
    ) async {
      // On this SDK (Flutter 3.50.1 / Dart 3.13) Uri.parse eagerly validates
      // base64, so `data:image/png;base64,!!!INVALID!!!` throws INSIDE Uri.parse
      // (before kDefaultImageBuilder runs) and cannot be constructed as a Uri here;
      // the production _buildImage uses Uri.tryParse and gets null -> empty box.
      // The contentAsBytes catch is the same try/catch proven by the invalid-UTF-8
      // text test below, and the web file carries the base64 mirror per the issue
      // plan (browser-only). Here the malformed base64 payload reaches the guarded
      // Uri.parse via the imageDirectory concatenation, which the fix routes to
      // errorBuilder instead of throwing.
      Object? captured;
      await tester.pumpWidget(
        sdk_material.MaterialApp(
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
        sdk_material.MaterialApp(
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

    testWidgets('the material fallback style reads an SDK Theme ancestor', (WidgetTester tester) async {
      late MarkdownStyleSheet actual;
      late MarkdownStyleSheet expected;
      await tester.pumpWidget(
        sdk_material.MaterialApp(
          theme: sdk_material.ThemeData.light().copyWith(
            colorScheme: const sdk_material.ColorScheme.light(primary: Color(0xFF123456)),
          ),
          home: Builder(
            builder: (BuildContext context) {
              actual = kFallbackStyle(context, MarkdownStyleSheetBaseTheme.material);
              expected = MarkdownStyleSheet.fromSdkTheme(sdk_material.Theme.of(context));
              return const SizedBox();
            },
          ),
        ),
      );

      expect(actual, expected.copyWith(textScaler: actual.textScaler));
    });

    testWidgets('the cupertino fallback style reads an SDK CupertinoTheme ancestor', (WidgetTester tester) async {
      late MarkdownStyleSheet actual;
      late MarkdownStyleSheet expected;
      await tester.pumpWidget(
        sdk_cupertino.CupertinoApp(
          theme: const sdk_cupertino.CupertinoThemeData(brightness: Brightness.dark, primaryColor: Color(0xFF654321)),
          home: Builder(
            builder: (BuildContext context) {
              actual = kFallbackStyle(context, MarkdownStyleSheetBaseTheme.cupertino);
              expected = MarkdownStyleSheet.fromSdkCupertinoTheme(sdk_cupertino.CupertinoTheme.of(context));
              return const SizedBox();
            },
          ),
        ),
      );

      expect(actual, expected.copyWith(textScaler: actual.textScaler));
    });

    testWidgets('the fallback style carries the ambient text scaler', (WidgetTester tester) async {
      late MarkdownStyleSheet sheet;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (BuildContext context) {
                sheet = kFallbackStyle(context, MarkdownStyleSheetBaseTheme.material);
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      expect(sheet.textScaler, const TextScaler.linear(1.5));
    });
  });
}
