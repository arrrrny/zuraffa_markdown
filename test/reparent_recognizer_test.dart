// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

void main() => defineTests();

void defineTests() {
  group('Reparenting', () {
    testWidgets('keeps a link recognizer tracking an in-flight pointer', (WidgetTester tester) async {
      final List<String> taps = <String>[];
      final GlobalKey key = GlobalKey();
      bool pointerDown = false;

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              final Widget child = MarkdownBody(
                key: key,
                data: '[content](https://example.com)',
                onTapLink: (String text, String? href, String title) => taps.add(text),
              );
              return Listener(
                onPointerDown: (_) => setState(() => pointerDown = true),
                onPointerUp: (_) => setState(() => pointerDown = false),
                child: pointerDown ? ColoredBox(color: const Color(0xFF00FF00), child: child) : child,
              );
            },
          ),
        ),
      );

      final TestGesture gesture = await tester.startGesture(tester.getCenter(find.textContaining('content')));
      // The pointer-down listener reparents the MarkdownBody under a
      // ColoredBox. Activation calls didChangeDependencies while the pointer
      // is still down, so the parse must not dispose the active recognizer.
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(taps, <String>['content']);
    });
  });
}
