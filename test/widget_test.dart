// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Markdown widget', () {
    testWidgets('MarkdownBody renders the markdown text', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'hello *world*')));

      expectTextStrings(tester.allWidgets, <String>['hello world']);
    });

    testWidgets('a fenced code block uses the supplied SyntaxHighlighter', (WidgetTester tester) async {
      final _RecordingHighlighter highlighter = _RecordingHighlighter();
      await tester.pumpWidget(boilerplate(MarkdownBody(data: '```\ncode\n```', syntaxHighlighter: highlighter)));

      expect(highlighter.sources, isNotEmpty);
      expect(highlighter.sources.single, contains('code'));
    });
  });

  group('Widget mutation regressions', () {
    testWidgets('one block under shrinkWrap is returned without an extra Column', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'only paragraph')));

      // The block itself is a Column; a wrapping MarkdownBody Column would make
      // the outer one hold a Column instead of the block's Wrap.
      final Column column = tester.widget<Column>(find.byType(Column).first);
      expect(column.children.single, isA<Wrap>());
    });

    testWidgets('multiple blocks use a min-size column aligned at the start', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'one\n\ntwo')));

      final Column column = tester.widget<Column>(find.byType(Column).first);
      expect(column.mainAxisSize, MainAxisSize.min);
      expect(column.crossAxisAlignment, CrossAxisAlignment.start);
    });

    testWidgets('fitContent false stretches the column', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'one\n\ntwo', fitContent: false)));

      final Column column = tester.widget<Column>(find.byType(Column).first);
      expect(column.crossAxisAlignment, CrossAxisAlignment.stretch);
    });

    testWidgets('Markdown builds a padded ListView', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Markdown(data: 'text')));
      final ListView byDefault = tester.widget<ListView>(find.byType(ListView));
      expect(byDefault.padding, const EdgeInsets.all(16.0));
      expect(byDefault.shrinkWrap, isFalse);

      const EdgeInsets padding = EdgeInsets.all(5);
      await tester.pumpWidget(
        boilerplate(const Markdown(key: Key('second'), data: 'text', padding: padding, shrinkWrap: true)),
      );
      final ListView explicit = tester.widget<ListView>(find.byType(ListView));
      expect(explicit.padding, padding);
      expect(explicit.shrinkWrap, isTrue);
    });

    testWidgets('Markdown noScroll wraps every block in the padding column', (WidgetTester tester) async {
      const EdgeInsets padding = EdgeInsets.all(3);
      await tester.pumpWidget(boilerplate(const Markdown(data: 'a\n\nb', noScroll: true, padding: padding)));

      expect(find.byType(ListView), findsNothing);
      final Column column = tester.widget<Column>(find.byType(Column).first);
      expect(column.children, isNotEmpty);
      for (final Widget child in column.children) {
        expect(child, isA<Padding>());
        expect((child as Padding).padding, padding);
      }
    });

    testWidgets('selectable content under an Overlay uses one SelectableRegion', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: MarkdownBody(data: 'hello', selectable: true)));

      expect(find.byType(SelectableRegion), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);
    });

    testWidgets('selectable content without an Overlay keeps per-block SelectableText', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'hello', selectable: true)));

      expect(find.byType(SelectableRegion), findsNothing);
      expect(find.byType(SelectableText), findsWidgets);
    });

    testWidgets('a custom context menu keeps the per-block SelectableText', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(
            data: 'hello',
            selectable: true,
            contextMenuBuilder: (BuildContext context, EditableTextState state) => const SizedBox(),
          ),
        ),
      );

      expect(find.byType(SelectableRegion), findsNothing);
      expect(find.byType(SelectableText), findsWidgets);
    });

    testWidgets('selectable content joins an ancestor SelectionArea', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(child: const MarkdownBody(data: 'hello', selectable: true)),
        ),
      );

      expect(find.byType(SelectableRegion), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);
    });
    testWidgets('a theme change reparses the markdown', (WidgetTester tester) async {
      Future<double?> headingSize(double size) async {
        final TextTheme textTheme = TextTheme(
          bodyMedium: const TextStyle(fontSize: 12),
          headlineSmall: TextStyle(fontSize: size),
        );
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Theme(
              data: ThemeData.light().copyWith(textTheme: textTheme),
              child: const MarkdownBody(data: '# head'),
            ),
          ),
        );
        final RichText rich = tester.widget<RichText>(find.byType(RichText).first);
        double? found;
        rich.text.visitChildren((InlineSpan span) {
          if (found != null) {
            return false;
          }
          if (span is TextSpan && span.style?.fontSize != null) {
            found = span.style!.fontSize;
            return false;
          }
          return true;
        });
        return found;
      }

      expect(await headingSize(30), 30);
      expect(await headingSize(50), 50);
    });

    testWidgets('an extension set change reparses the markdown', (WidgetTester tester) async {
      Future<String> rendered(md.ExtensionSet set) async {
        await tester.pumpWidget(boilerplate(MarkdownBody(data: '~~x~~', extensionSet: set)));
        final RichText rich = tester.widget<RichText>(find.byType(RichText).first);
        return rich.text.toPlainText(includeSemanticsLabels: false);
      }

      expect(await rendered(md.ExtensionSet(<md.BlockSyntax>[], <md.InlineSyntax>[])), '~~x~~');
      expect(await rendered(md.ExtensionSet(<md.BlockSyntax>[], <md.InlineSyntax>[md.StrikethroughSyntax()])), 'x');
    });

    testWidgets('turning selectable off disposes the selection delegate', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'hello', selectable: true)));
      expect(find.byType(SelectionContainer), findsWidgets);

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'hello')));
      expect(find.byType(SelectionContainer), findsNothing);
    });

    testWidgets('visitElementAfterWithContext forwards preferred and parent styles in order', (
      WidgetTester tester,
    ) async {
      final _StyleRecorder recorder = _StyleRecorder();
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '*hi*',
            styleSheet: MarkdownStyleSheet(p: const TextStyle(fontSize: 11), em: const TextStyle(fontSize: 33)),
            builders: <String, MarkdownElementBuilder>{'em': recorder},
          ),
        ),
      );

      expect(recorder.preferred?.fontSize, 33);
      expect(recorder.parent?.fontSize, 11);
    });

    testWidgets('a partial selection reports its own offsets', (WidgetTester tester) async {
      final List<(String, TextSelection)> reported = <(String, TextSelection)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: MarkdownBody(
              data: 'First paragraph alpha.',
              selectable: true,
              onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {
                if (text != null) {
                  reported.add((text, selection));
                }
              },
            ),
          ),
        ),
      );

      final Offset start = positionInRenderedParagraph(tester, 'First paragraph alpha.', 4) + const Offset(0, 5);
      final Offset end = positionInRenderedParagraph(tester, 'First paragraph alpha.', 12) + const Offset(0, 5);
      final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await tester.pump();
      await gesture.moveTo(end);
      await gesture.up();
      await tester.pump();

      expect(reported, isNotEmpty);
      final (String text, TextSelection selection) = reported.last;
      expect(text, 'First paragraph alpha.');
      expect(selection, isNot(const TextSelection(baseOffset: 0, extentOffset: 20)));
    });
  });
}

class _StyleRecorder extends MarkdownElementBuilder {
  TextStyle? preferred;
  TextStyle? parent;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    preferred = preferredStyle;
    parent = parentStyle;
    return null;
  }
}

class _RecordingHighlighter extends SyntaxHighlighter {
  final List<String> sources = <String>[];

  @override
  TextSpan format(String source) {
    sources.add(source);
    return TextSpan(text: source);
  }
}
