// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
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

    testWidgets('a dependency change without an input change keeps the parsed spans', (WidgetTester tester) async {
      Future<InlineSpan> pump(Size size) async {
        await tester.pumpWidget(
          boilerplate(
            MediaQuery(
              data: MediaQueryData(size: size),
              child: const MarkdownBody(data: 'hello'),
            ),
          ),
        );
        return tester.widget<RichText>(find.byType(RichText).first).text;
      }

      final InlineSpan first = await pump(const Size(100, 100));
      final InlineSpan second = await pump(const Size(200, 200));
      expect(identical(first, second), isTrue);
    });

    testWidgets('an equal extension set instance does not reparse', (WidgetTester tester) async {
      final List<md.InlineSyntax> inline = <md.InlineSyntax>[md.StrikethroughSyntax()];
      Future<InlineSpan> pump(md.ExtensionSet set) async {
        await tester.pumpWidget(boilerplate(MarkdownBody(data: '~~x~~', extensionSet: set)));
        return tester.widget<RichText>(find.byType(RichText).first).text;
      }

      final InlineSpan first = await pump(md.ExtensionSet(<md.BlockSyntax>[], inline));
      // A different set and list instance with the same elements: equal.
      final InlineSpan second = await pump(md.ExtensionSet(<md.BlockSyntax>[], List<md.InlineSyntax>.of(inline)));
      expect(identical(first, second), isTrue);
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
            data: '> quote',
            styleSheet: MarkdownStyleSheet(blockquote: const TextStyle(fontSize: 33)),
            builders: <String, MarkdownElementBuilder>{'blockquote': recorder},
          ),
        ),
      );

      expect(recorder.preferred?.fontSize, 33);
      expect(recorder.parent, isNull);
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
    testWidgets('a four-asterisk run keeps the punctuation bold', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '**word****:**')));
      final RichText rich = tester.widget<RichText>(find.byType(RichText).first);
      expect(rich.text.toPlainText(includeSemanticsLabels: false), 'word:');
    });

    testWidgets('relaxed emphasis closes a punctuation run before an attached suffix', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '**"text"**처럼', relaxedEmphasis: true)));
      expect(_hasBold(tester), isTrue);
    });

    testWidgets('relaxed emphasis opens after a preceding punctuation character', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '"**"text"**처럼', relaxedEmphasis: true)));
      expect(_hasBold(tester), isTrue);
    });

    testWidgets('relaxed emphasis leaves a backslash-escaped closer literal', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '**abc\\**처럼', relaxedEmphasis: true)));
      expect(_hasBold(tester), isFalse);
    });

    testWidgets('relaxed emphasis refuses content across a slash', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '**a/b"**처럼', relaxedEmphasis: true)));
      expect(_hasBold(tester), isTrue);
    });

    testWidgets('an extra blank line becomes one line of space', (WidgetTester tester) async {
      Future<int> blanks(String data) async {
        await tester.pumpWidget(boilerplate(MarkdownBody(data: data)));
        return find.byWidgetPredicate((Widget widget) => widget is SizedBox && widget.height != null).evaluate().length;
      }

      final int single = await blanks('a\n\nb');
      expect(await blanks('a\n\n\n\nb'), single + 2);
      // A run next to a container line is left alone so it cannot split it.
      final int listSingle = await blanks('a\n\n- item');
      expect(await blanks('a\n\n\n- item'), listSingle);
      // A comma line is not a container, so the run is still preserved.
      final int commaSingle = await blanks('a\n\n,b');
      expect(await blanks('a\n\n\n,b'), commaSingle + 1);
      // A blockquote line is a container: the run is left alone.
      final int quoteSingle = await blanks('a\n\n> quote');
      expect(await blanks('a\n\n\n> quote'), quoteSingle);
      // A line starting with && is not a container: the run is preserved.
      final int ampSingle = await blanks('a\n\n&& b');
      expect(await blanks('a\n\n\n&& b'), ampSingle + 1);
    });

    testWidgets('a fenced code block keeps blank lines inside it untouched', (WidgetTester tester) async {
      Future<int> blanks(String data) async {
        await tester.pumpWidget(boilerplate(MarkdownBody(data: data)));
        return find.byWidgetPredicate((Widget widget) => widget is SizedBox && widget.height != null).evaluate().length;
      }

      final int open = await blanks('```\nx\n\n\ny');
      expect(open, 0);
      // A longer fence closes the block, so the run after it is preserved.
      expect(await blanks('```\nx\n````\n\n\ny'), greaterThan(0));
      // A different fence character does not close it.
      expect(await blanks('```\nx\n~~~\n\n\ny'), 0);
      // An info string on the would-be closer keeps the block open.
      expect(await blanks('```\nx\n``` dart\n\n\ny'), 0);
      // An info string on the opener is still a fence.
      expect(await blanks('```dart\nx\n\n\ny'), 0);
    });
    testWidgets('a fragment link reveals a heading far above the viewport', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: SizedBox(
              height: 200,
              child: Markdown(controller: controller, data: '# Target\n\n${'filler paragraph\n\n' * 120}[go](#target)'),
            ),
          ),
        ),
      );

      // Go to the bottom first: the heading is unbuilt and far above.
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pump();
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(controller.offset, lessThan(controller.position.maxScrollExtent));
      expect(find.text('Target'), findsOneWidget);
    });

    testWidgets('turning joinSelectedBlocks off disposes the selection delegate', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '', joinSelectedBlocks: true)));
      expect(find.byType(SelectionContainer), findsWidgets);

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '')));
      expect(find.byType(SelectionContainer), findsNothing);
    });

    testWidgets('a four-asterisk run keeps a slash inside the bold content', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '**word/****:**')));
      final RichText rich = tester.widget<RichText>(find.byType(RichText).first);
      expect(rich.text.toPlainText(includeSemanticsLabels: false), 'word/:');
      expect(_hasBold(tester), isTrue);
    });

    testWidgets('a four-asterisk run does not absorb a star inside its content', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '**a*b****:**')));
      final RichText rich = tester.widget<RichText>(find.byType(RichText).first);
      expect(rich.text.toPlainText(includeSemanticsLabels: false), 'ab*:**');
    });

    testWidgets('a four-asterisk run requires punctuation after the closing run', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '**a*****:**')));
      final RichText rich = tester.widget<RichText>(find.byType(RichText).first);
      expect(rich.text.toPlainText(includeSemanticsLabels: false), 'a***:**');
    });

    testWidgets('a selection reaching the end of a block reports the block text and offsets', (
      WidgetTester tester,
    ) async {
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
      final Offset end = positionInRenderedParagraph(tester, 'First paragraph alpha.', 22) + const Offset(0, 5);
      final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await tester.pump();
      await gesture.moveTo(end);
      await gesture.up();
      await tester.pump();

      expect(reported, isNotEmpty);
      final (String text, TextSelection selection) = reported.last;
      expect(text, 'First paragraph alpha.');
      expect(selection.baseOffset, 4);
      expect(selection.extentOffset, 22);
    });

    testWidgets('a wrapped selectable block reports its full paragraph text', (WidgetTester tester) async {
      final List<(String, TextSelection)> reported = <(String, TextSelection)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: MarkdownBody(
              data: '@@sel@@',
              selectable: true,
              blockSyntaxes: <md.BlockSyntax>[_WrappedSelectionSyntax()],
              builders: <String, MarkdownElementBuilder>{'xsel': _WrappedSelectionBuilder()},
              onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {
                if (text != null) {
                  reported.add((text, selection));
                }
              },
            ),
          ),
        ),
      );

      final Offset start = positionInRenderedParagraph(tester, 'wrapped block text', 8);
      final Offset end = positionInRenderedParagraph(tester, 'wrapped block text', 13);
      final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await tester.pump();
      await gesture.moveTo(end);
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(reported, isNotEmpty);
      final (String text, TextSelection selection) = reported.last;
      expect(text, 'wrapped block text');
      expect(selection.textInside(text), 'block');
    });
  });

  group('Widget input changes re-parse (regression #188)', () {
    // didUpdateWidget must re-parse when ANY builder-consumed input changes,
    // not just the inputs it currently compares. Each test rebuilds the same
    // tree with no key so the update flows through didUpdateWidget; on the
    // unfixed tree the stale output is observable.

    testWidgets('onTapLink null -> non-null adds the 48px link tap target', (WidgetTester tester) async {
      int tapTargets() => tester
          .widgetList<ConstrainedBox>(find.byType(ConstrainedBox))
          .where((b) => b.constraints.minWidth == 48 && b.constraints.minHeight == 48)
          .length;

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '[click](https://example.com)')));
      expect(tapTargets(), 0);

      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(data: '[click](https://example.com)', onTapLink: (String text, String? href, String title) {}),
        ),
      );
      expect(tapTargets(), 1, reason: 'a non-null onTapLink must re-parse and add the 48px tap target');
    });

    testWidgets('swapping syntaxHighlighter without a key re-parses the code', (WidgetTester tester) async {
      final _RecordingHighlighter first = _RecordingHighlighter();
      final _RecordingHighlighter second = _RecordingHighlighter();
      await tester.pumpWidget(boilerplate(MarkdownBody(data: '```\ncode\n```', syntaxHighlighter: first)));
      expect(first.sources, contains('code'));

      await tester.pumpWidget(boilerplate(MarkdownBody(data: '```\ncode\n```', syntaxHighlighter: second)));
      expect(second.sources, contains('code'), reason: 'a new syntaxHighlighter must re-parse and format with it');
    });

    testWidgets('switching styleSheetTheme without a key re-parses the heading style', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: '# Head', styleSheetTheme: MarkdownStyleSheetBaseTheme.material)),
      );
      final TextStyle? before = _styleForText(tester, 'Head');

      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: '# Head', styleSheetTheme: MarkdownStyleSheetBaseTheme.cupertino)),
      );
      expect(
        _styleForText(tester, 'Head'),
        isNot(equals(before)),
        reason: 'a new styleSheetTheme must re-parse with the new fallback styles',
      );
    });

    testWidgets('swapping softLineBreak without a key re-parses the soft break', (WidgetTester tester) async {
      Future<String> plain() async {
        final RichText rich = tester.widget<RichText>(find.byType(RichText).first);
        return rich.text.toPlainText(includeSemanticsLabels: false);
      }

      // A leading space after the soft break is stripped when false and kept
      // when true — a real behavioural split, not a mask.
      await tester.pumpWidget(boilerplate(MarkdownBody(data: 'a\n b', softLineBreak: false)));
      expect(await plain(), 'a\nb');

      await tester.pumpWidget(boilerplate(MarkdownBody(data: 'a\n b', softLineBreak: true)));
      expect(await plain(), 'a\n b', reason: 'a new softLineBreak must re-parse');
    });

    testWidgets('swapping builders without a key re-parses with the new builder', (WidgetTester tester) async {
      final _CountingBuilder first = _CountingBuilder();
      final _CountingBuilder second = _CountingBuilder();
      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: '*hi*', builders: <String, MarkdownElementBuilder>{'em': first})),
      );
      expect(first.count, 1);

      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: '*hi*', builders: <String, MarkdownElementBuilder>{'em': second})),
      );
      expect(second.count, 1, reason: 'a new builders map must re-parse with the new builder');
    });

    testWidgets('swapping paddingBuilders without a key re-parses with the new padding', (WidgetTester tester) async {
      final _CountingPaddingBuilder first = _CountingPaddingBuilder(10);
      final _CountingPaddingBuilder second = _CountingPaddingBuilder(30);
      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: 'text', paddingBuilders: <String, MarkdownPaddingBuilder>{'p': first})),
      );
      expect(first.count, 1);

      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: 'text', paddingBuilders: <String, MarkdownPaddingBuilder>{'p': second})),
      );
      expect(second.count, 1, reason: 'a new paddingBuilders map must re-parse with the new padding');
    });

    testWidgets('onTapText null -> set without a key re-parses and wires the tap', (WidgetTester tester) async {
      final List<String> tapped = <String>[];
      await tester.pumpWidget(MaterialApp(home: MarkdownBody(data: 'tap me', selectable: true)));
      await tester.tap(find.text('tap me'));
      await tester.pump();
      expect(tapped, isEmpty, reason: 'a null onTapText must not fire');

      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(data: 'tap me', selectable: true, onTapText: () => tapped.add('fired')),
        ),
      );
      await tester.tap(find.text('tap me'));
      await tester.pump();
      expect(tapped, <String>['fired'], reason: 'a new onTapText must re-parse and wire the tap');
    });

    testWidgets('an equal builders map does not needlessly re-parse (negative control)', (WidgetTester tester) async {
      final _CountingBuilder builder = _CountingBuilder();
      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: '*hi*', builders: <String, MarkdownElementBuilder>{'em': builder})),
      );
      expect(builder.count, 1);

      // Equal contents in a fresh map: must NOT re-parse.
      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: '*hi*', builders: <String, MarkdownElementBuilder>{'em': builder})),
      );
      expect(builder.count, 1, reason: 'an equal builders map must not re-parse');
    });
  });

  group('Deprecated syntax', () {
    test('the task list syntax still parses a checkbox', () {
      // ignore: deprecated_member_use
      final md.Document document = md.Document(inlineSyntaxes: <md.InlineSyntax>[TaskListSyntax()]);
      final List<md.Node> nodes = document.parseInline('[x] item');

      final md.Element input = nodes.whereType<md.Element>().single;
      expect(input.tag, 'input');
      expect(input.attributes['checked'], 'true');
    });
    testWidgets('a fragment link to a built heading is handled, not forwarded', (WidgetTester tester) async {
      final List<String?> forwarded = <String?>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[go](#target)\n\n# Target',
            onTapLink: (String text, String? href, String title) {
              forwarded.add(href);
            },
          ),
        ),
      );

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(forwarded, isEmpty);
    });

    testWidgets('a fragment link answers a tap beside its glyphs', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: SizedBox(
              height: 200,
              child: Markdown(
                controller: controller,
                data: '[goto](#target) and more words after it\n\n${'filler paragraph\n\n' * 100}# Target',
              ),
            ),
          ),
        ),
      );

      final (Rect run, Rect space) = _runAndNextSpace(tester, 'goto');
      // A blank point inside the widened target, just right of the run.
      final double x = (space.center.dx).clamp(run.center.dx - 20, run.center.dx + 20);
      await tester.tapAt(Offset(x, run.center.dy));
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(0));
    });
  });
}

(Rect, Rect) _runAndNextSpace(WidgetTester tester, String needle) {
  final RenderParagraph box = tester.allRenderObjects.whereType<RenderParagraph>().first;
  final String plain = box.text.toPlainText(includeSemanticsLabels: false);
  final int start = plain.indexOf(needle);
  expect(start, isNonNegative, reason: 'needle "$needle" not in "$plain"');
  final Rect run = box
      .getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: start + needle.length))
      .first
      .toRect();
  final Rect space = box
      .getBoxesForSelection(TextSelection(baseOffset: start + needle.length, extentOffset: start + needle.length + 1))
      .first
      .toRect();
  final Offset origin = box.localToGlobal(Offset.zero);
  return (run.shift(origin), space.shift(origin));
}

bool _hasBold(WidgetTester tester) {
  bool found = false;
  for (final RichText rich in tester.widgetList<RichText>(find.byType(RichText))) {
    rich.text.visitChildren((InlineSpan span) {
      if (span is TextSpan && span.style?.fontWeight == FontWeight.bold) {
        found = true;
        return false;
      }
      return true;
    });
  }
  return found;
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

class _WrappedSelectionSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^@@sel@@$');

  @override
  md.Node? parse(md.BlockParser parser) {
    parser.advance();
    return md.Element('xsel', <md.Node>[]);
  }
}

class _WrappedSelectionBuilder extends MarkdownElementBuilder {
  @override
  bool isBlockElement() => true;

  @override
  Widget? visitElementAfterWithContextAndChild(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
    Widget? child,
  ) {
    return const _WrappedSelection();
  }
}

class _WrappedSelection extends StatefulWidget {
  const _WrappedSelection();

  @override
  State<_WrappedSelection> createState() => _WrappedSelectionState();
}

class _WrappedSelectionState extends State<_WrappedSelection> {
  final NewlineJoiningSelectionDelegate _delegate = NewlineJoiningSelectionDelegate();

  @override
  void dispose() {
    _delegate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SelectionContainer(
      delegate: _delegate,
      child: const Padding(padding: EdgeInsets.all(4), child: Text('wrapped block text')),
    );
  }
}

class _CountingBuilder extends MarkdownElementBuilder {
  int count = 0;

  @override
  void visitElementBefore(md.Element element) => count += 1;
}

class _CountingPaddingBuilder extends MarkdownPaddingBuilder {
  int count = 0;
  final double horizontal;

  _CountingPaddingBuilder(this.horizontal);

  @override
  void visitElementBefore(md.Element element) => count += 1;

  @override
  EdgeInsets getPadding() => EdgeInsets.symmetric(horizontal: horizontal);
}

TextStyle? _styleForText(WidgetTester tester, String target) {
  for (final RichText rich in tester.widgetList<RichText>(find.byType(RichText))) {
    final TextStyle? style = _findSpanStyle(rich.text, target);
    if (style != null) {
      return style;
    }
  }
  return null;
}

TextStyle? _findSpanStyle(InlineSpan span, String target) {
  if (span is TextSpan && span.text == target) {
    return span.style;
  }
  final List<InlineSpan>? children = span is TextSpan ? span.children : null;
  if (children == null) {
    return null;
  }
  for (final InlineSpan child in children) {
    final TextStyle? found = _findSpanStyle(child, target);
    if (found != null) {
      return found;
    }
  }
  return null;
}
