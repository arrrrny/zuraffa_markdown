// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

void main() => defineTests();

void defineTests() {
  group('selectionControls', () {
    // Pin the platform so the default controls are known and differ from the
    // ones each test passes in. The override is reset through addTearDown
    // inside the test body: a group-level tearDown runs after the binding's
    // post-test invariant check and trips it.
    void pinPlatform() {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
    }

    testWidgets('defaults to the platform-adaptive controls on the shared surface', (WidgetTester tester) async {
      pinPlatform();
      await tester.pumpWidget(const MaterialApp(home: MarkdownBody(data: 'Selectable text', selectable: true)));

      final SelectableRegion region = tester.widget<SelectableRegion>(find.byType(SelectableRegion));

      expect(region.selectionControls, same(cupertinoDesktopTextSelectionHandleControls));
    });

    testWidgets('forwards custom controls to the shared selection surface', (WidgetTester tester) async {
      pinPlatform();
      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(
            data: 'Selectable text',
            selectable: true,
            selectionControls: materialTextSelectionHandleControls,
          ),
        ),
      );

      final SelectableRegion region = tester.widget<SelectableRegion>(find.byType(SelectableRegion));

      expect(region.selectionControls, same(materialTextSelectionHandleControls));
    });

    testWidgets('forwards custom controls to per-block selectable text', (WidgetTester tester) async {
      pinPlatform();
      Widget customContextMenuBuilder(BuildContext context, EditableTextState editableTextState) {
        return const SizedBox.shrink();
      }

      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(
            data: 'Selectable text',
            selectable: true,
            contextMenuBuilder: customContextMenuBuilder,
            selectionControls: materialTextSelectionHandleControls,
          ),
        ),
      );

      // A custom editable-text toolbar keeps the per-block SelectableText
      // implementation, which carries the controls itself.
      final SelectableText text = tester.widget<SelectableText>(find.byType(SelectableText));

      expect(text.selectionControls, same(materialTextSelectionHandleControls));
    });

    testWidgets('updating controls reaches the per-block selectable text', (WidgetTester tester) async {
      pinPlatform();
      Widget customContextMenuBuilder(BuildContext context, EditableTextState editableTextState) {
        return const SizedBox.shrink();
      }

      Widget app(TextSelectionControls controls) => MaterialApp(
        home: MarkdownBody(
          data: 'Selectable text',
          selectable: true,
          contextMenuBuilder: customContextMenuBuilder,
          selectionControls: controls,
        ),
      );

      await tester.pumpWidget(app(materialTextSelectionHandleControls));
      await tester.pumpWidget(app(cupertinoTextSelectionHandleControls));

      final SelectableText text = tester.widget<SelectableText>(find.byType(SelectableText));

      expect(text.selectionControls, same(cupertinoTextSelectionHandleControls));
    });
  });
}
