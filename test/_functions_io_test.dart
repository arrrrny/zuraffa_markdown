// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/src/_functions_io.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

void main() => defineTests();

void defineTests() {
  group('IO platform functions', () {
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
