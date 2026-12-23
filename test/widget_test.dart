// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Markdown widget', () {
    testWidgets('MarkdownBody renders the markdown text', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        boilerplate(const MarkdownBody(data: 'hello *world*')),
      );

      expectTextStrings(tester.allWidgets, <String>['hello world']);
    });

    testWidgets('a fenced code block uses the supplied SyntaxHighlighter', (
      WidgetTester tester,
    ) async {
      final _RecordingHighlighter highlighter = _RecordingHighlighter();
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(data: '```\ncode\n```', syntaxHighlighter: highlighter),
        ),
      );

      expect(highlighter.sources, isNotEmpty);
      expect(highlighter.sources.single, contains('code'));
    });
  });

  group('Widget mutation regressions', () {
    testWidgets('one block under shrinkWrap is returned without a Column', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        boilerplate(const MarkdownBody(data: 'only paragraph')),
      );

      expect(find.byType(Column), findsNothing);
    });

    testWidgets('multiple blocks use a min-size column aligned at the start', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        boilerplate(const MarkdownBody(data: 'one\n\ntwo')),
      );

      final Column column = tester.widget<Column>(find.byType(Column).first);
      expect(column.mainAxisSize, MainAxisSize.min);
      expect(column.crossAxisAlignment, CrossAxisAlignment.start);
    });

    testWidgets('fitContent false stretches the column', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        boilerplate(const MarkdownBody(data: 'one\n\ntwo', fitContent: false)),
      );

      final Column column = tester.widget<Column>(find.byType(Column).first);
      expect(column.crossAxisAlignment, CrossAxisAlignment.stretch);
    });

    testWidgets('Markdown builds a padded ListView', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(boilerplate(const Markdown(data: 'text')));
      final ListView byDefault = tester.widget<ListView>(find.byType(ListView));
      expect(byDefault.padding, const EdgeInsets.all(16.0));
      expect(byDefault.shrinkWrap, isFalse);

      const EdgeInsets padding = EdgeInsets.all(5);
      await tester.pumpWidget(
        boilerplate(
          const Markdown(
            key: Key('second'),
            data: 'text',
            padding: padding,
            shrinkWrap: true,
          ),
        ),
      );
      final ListView explicit = tester.widget<ListView>(find.byType(ListView));
      expect(explicit.padding, padding);
      expect(explicit.shrinkWrap, isTrue);
    });

    testWidgets('Markdown noScroll wraps every block in the padding column', (
      WidgetTester tester,
    ) async {
      const EdgeInsets padding = EdgeInsets.all(3);
      await tester.pumpWidget(
        boilerplate(
          const Markdown(data: 'a\n\nb', noScroll: true, padding: padding),
        ),
      );

      expect(find.byType(ListView), findsNothing);
      final Column column = tester.widget<Column>(find.byType(Column).first);
      expect(column.children, hasLength(2));
      for (final Widget child in column.children) {
        expect(child, isA<Padding>());
        expect((child as Padding).padding, padding);
      }
    });

    testWidgets(
      'selectable content under an Overlay uses one SelectableRegion',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: MarkdownBody(data: 'hello', selectable: true),
          ),
        );

        expect(find.byType(SelectableRegion), findsOneWidget);
        expect(find.byType(SelectableText), findsNothing);
      },
    );

    testWidgets(
      'selectable content without an Overlay keeps per-block SelectableText',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          boilerplate(const MarkdownBody(data: 'hello', selectable: true)),
        );

        expect(find.byType(SelectableRegion), findsNothing);
        expect(find.byType(SelectableText), findsWidgets);
      },
    );

    testWidgets('a custom context menu keeps the per-block SelectableText', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(
            data: 'hello',
            selectable: true,
            contextMenuBuilder: (
              BuildContext context,
              EditableTextState state,
            ) => const SizedBox(),
          ),
        ),
      );

      expect(find.byType(SelectableRegion), findsNothing);
      expect(find.byType(SelectableText), findsWidgets);
    });

    testWidgets('selectable content joins an ancestor SelectionArea', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            child: const MarkdownBody(data: 'hello', selectable: true),
          ),
        ),
      );

      expect(find.byType(SelectableRegion), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);
    });

    testWidgets('selection controls follow the platform', (
      WidgetTester tester,
    ) async {
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const Map<TargetPlatform, TextSelectionControls> expected =
          <TargetPlatform, TextSelectionControls>{
            TargetPlatform.android: materialTextSelectionHandleControls,
            TargetPlatform.fuchsia: materialTextSelectionHandleControls,
            TargetPlatform.linux: desktopTextSelectionHandleControls,
            TargetPlatform.windows: desktopTextSelectionHandleControls,
            TargetPlatform.iOS: cupertinoTextSelectionHandleControls,
            TargetPlatform.macOS: cupertinoDesktopTextSelectionHandleControls,
          };

      for (final MapEntry<TargetPlatform, TextSelectionControls> entry
          in expected.entries) {
        debugDefaultTargetPlatformOverride = entry.key;
        await tester.pumpWidget(
          MaterialApp(
            home: MarkdownBody(
              key: ValueKey<TargetPlatform>(entry.key),
              data: 'hello',
              selectable: true,
            ),
          ),
        );
        final SelectableRegion region = tester.widget<SelectableRegion>(
          find.byType(SelectableRegion),
        );
        expect(region.selectionControls, entry.value, reason: '${entry.key}');
      }
    });
  });
}

class _RecordingHighlighter extends SyntaxHighlighter {
  final List<String> sources = <String>[];

  @override
  TextSpan format(String source) {
    sources.add(source);
    return TextSpan(text: source);
  }
}
