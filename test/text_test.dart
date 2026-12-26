// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Data', () {
    testWidgets('simple data', (WidgetTester tester) async {
      // extract to variable; if run with --track-widget-creation using const
      // widgets aren't necessarily identical if created on different lines.
      const Markdown markdown = Markdown(data: 'Data1');

      await tester.pumpWidget(boilerplate(markdown));
      expectTextStrings(tester.allWidgets, <String>['Data1']);

      final String stateBefore = dumpRenderView();
      await tester.pumpWidget(boilerplate(markdown));
      final String stateAfter = dumpRenderView();
      expect(stateBefore, equals(stateAfter));

      await tester.pumpWidget(boilerplate(const Markdown(data: 'Data2')));
      expectTextStrings(tester.allWidgets, <String>['Data2']);
    });
  });

  group('Text', () {
    testWidgets('Empty string', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '')));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectWidgetTypes(widgets, <Type>[MarkdownBody, Column]);
    });

    testWidgets('Simple string', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: 'Hello')));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectWidgetTypes(widgets, <Type>[MarkdownBody, Column, Wrap, Text, RichText]);
      expectTextStrings(widgets, <String>['Hello']);
    });
  });

  group('Leading spaces', () {
    testWidgets(
      // Example 192 from the GitHub Flavored Markdown specification.
      'leading space are ignored',
      (WidgetTester tester) async {
        const String data = '  aaa\n bbb';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
        expectWidgetTypes(widgets, <Type>[MarkdownBody, Column, Wrap, Text, RichText]);
        expectTextStrings(widgets, <String>['aaa\nbbb']);
      },
    );
  });

  group('Line Break', () {
    testWidgets(
      // Example 654 from the GitHub Flavored Markdown specification.
      'two spaces at end of line inside a block element',
      (WidgetTester tester) async {
        const String data = 'line 1  \nline 2';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
        expectWidgetTypes(widgets, <Type>[MarkdownBody, Column, Wrap, Text, RichText]);
        expectTextStrings(widgets, <String>['line 1\nline 2']);
      },
    );

    testWidgets(
      // Example 655 from the GitHub Flavored Markdown specification.
      'backslash at end of line inside a block element',
      (WidgetTester tester) async {
        const String data = 'line 1\\\nline 2';
        await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

        final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
        expectWidgetTypes(widgets, <Type>[MarkdownBody, Column, Wrap, Text, RichText]);
        expectTextStrings(widgets, <String>['line 1\nline 2']);
      },
    );

    testWidgets('non-applicable line break', (WidgetTester tester) async {
      const String data = 'line 1.\nline 2.';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectWidgetTypes(widgets, <Type>[MarkdownBody, Column, Wrap, Text, RichText]);
      expectTextStrings(widgets, <String>['line 1.\nline 2.']);
    });

    testWidgets('non-applicable line break', (WidgetTester tester) async {
      const String data = 'line 1.\nline 2.';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectWidgetTypes(widgets, <Type>[MarkdownBody, Column, Wrap, Text, RichText]);
      expectTextStrings(widgets, <String>['line 1.\nline 2.']);
    });

    testWidgets('soft line break', (WidgetTester tester) async {
      const String data = 'line 1.\nline 2.';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data, softLineBreak: true)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectWidgetTypes(widgets, <Type>[MarkdownBody, Column, Wrap, Text, RichText]);
      expectTextStrings(widgets, <String>['line 1.\nline 2.']);
    });
  });

  group('Selectable', () {
    testWidgets('header with line of text', (WidgetTester tester) async {
      const String data = '# Title\nHello _World_!';
      await tester.pumpWidget(
        boilerplate(
          const MediaQuery(
            data: MediaQueryData(),
            child: Markdown(data: data, selectable: true),
          ),
        ),
      );

      expect(find.byType(SelectableText), findsNWidgets(2));
    });

    testWidgets('header with line of text and onTap callback', (WidgetTester tester) async {
      const String data = '# Title\nHello _World_!';
      String? textTapResults;

      await tester.pumpWidget(
        boilerplate(
          MediaQuery(
            data: const MediaQueryData(),
            child: Markdown(data: data, selectable: true, onTapText: () => textTapResults = 'Text has been tapped.'),
          ),
        ),
      );

      final Iterable<Widget> selectableWidgets = tester.widgetList(find.byType(SelectableText));
      expect(selectableWidgets.length, 2);

      final SelectableText selectableTitle = selectableWidgets.first as SelectableText;
      expect(selectableTitle, isNotNull);
      expect(selectableTitle.onTap, isNotNull);
      selectableTitle.onTap!();
      expect(textTapResults == 'Text has been tapped.', true);

      textTapResults = null;
      final SelectableText selectableText = selectableWidgets.last as SelectableText;
      expect(selectableText, isNotNull);
      expect(selectableText.onTap, isNotNull);
      selectableText.onTap!();
      expect(textTapResults == 'Text has been tapped.', true);
    });

    testWidgets('region path reports onTapText for plain text', (WidgetTester tester) async {
      int taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(data: 'Plain text block', selectable: true, onTapText: () => taps++),
        ),
      );

      // The shared selection surface is in use, so the tap is carried by the
      // ancestor gesture detector rather than SelectableText.onTap.
      expect(find.byType(SelectableRegion), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);

      await tester.tap(find.text('Plain text block'));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('region path lets a link win the tap over onTapText', (WidgetTester tester) async {
      int textTaps = 0;
      final List<MarkdownLink> linkTaps = <MarkdownLink>[];
      await tester.pumpWidget(
        MaterialApp(
          home: MarkdownBody(
            data: 'Tap [the link](https://example.com).',
            selectable: true,
            onTapText: () => textTaps++,
            onTapLink: (String text, String? href, String title) => linkTaps.add(MarkdownLink(text, href, title)),
          ),
        ),
      );

      expect(find.byType(SelectableRegion), findsOneWidget);

      await tester.tapOnText(find.textRange.ofSubstring('the link'));
      await tester.pump();
      expect(linkTaps, hasLength(1));
      expect(linkTaps.single.destination, 'https://example.com');
      expect(textTaps, 0);
    });

    testWidgets('Selectable without onSelectionChanged', (WidgetTester tester) async {
      const String data = '# abc def ghi\njkl opq';

      await tester.pumpWidget(
        const MaterialApp(
          home: Material(child: MarkdownBody(data: data, selectable: true)),
        ),
      );

      // Find the positions before character 'd' and 'f'.
      // The caret origin sits on the line's top edge; nudge into the glyphs so
      // the pointer is inside the text's hit-test area.
      final Offset dPos = positionInRenderedParagraph(tester, 'abc def ghi', 4) + const Offset(0, 5);
      final Offset fPos = positionInRenderedParagraph(tester, 'abc def ghi', 6) + const Offset(0, 5);
      // Select from 'd' until 'f'.
      final TestGesture firstGesture = await tester.startGesture(dPos, kind: PointerDeviceKind.mouse);
      addTearDown(firstGesture.removePointer);
      await tester.pump();
      await firstGesture.moveTo(Offset.lerp(dPos, fPos, 0.5)!);
      await tester.pump();
      await firstGesture.moveTo(fPos);
      await firstGesture.up();
      await tester.pump();

      // Find the positions before character 'j' and 'o'.
      final Offset jPos = positionInRenderedParagraph(tester, 'jkl opq', 0);
      final Offset oPos = positionInRenderedParagraph(tester, 'jkl opq', 4);
      // Select from 'j' until 'o'.
      final TestGesture secondGesture = await tester.startGesture(jPos, kind: PointerDeviceKind.mouse);
      addTearDown(secondGesture.removePointer);
      await tester.pump();
      await secondGesture.moveTo(Offset.lerp(jPos, oPos, 0.5)!);
      await tester.pump();
      await secondGesture.moveTo(oPos);
      await secondGesture.up();
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('header with line of text and onSelectionChanged callback', (WidgetTester tester) async {
      const String data = '# abc def ghi\njkl opq';
      String? selectableText;
      String? selectedText;
      void onSelectionChanged(String? text, TextSelection selection, SelectionChangedCause? cause) {
        selectableText = text;
        selectedText = text != null ? selection.textInside(text) : null;
      }

      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: MarkdownBody(data: data, selectable: true, onSelectionChanged: onSelectionChanged),
          ),
        ),
      );

      // Find the positions before character 'd' and 'f'.
      // The caret origin sits on the line's top edge; nudge into the glyphs so
      // the pointer is inside the text's hit-test area.
      final Offset dPos = positionInRenderedParagraph(tester, 'abc def ghi', 4) + const Offset(0, 5);
      final Offset fPos = positionInRenderedParagraph(tester, 'abc def ghi', 6) + const Offset(0, 5);
      // Select from 'd' until 'f'.
      final TestGesture firstGesture = await tester.startGesture(dPos, kind: PointerDeviceKind.mouse);
      addTearDown(firstGesture.removePointer);
      await tester.pump();
      await firstGesture.moveTo(Offset.lerp(dPos, fPos, 0.5)!);
      await tester.pump();
      await firstGesture.moveTo(fPos);
      await firstGesture.up();
      await tester.pump();

      expect(selectableText, 'abc def ghi');
      expect(selectedText, 'de');

      // Find the positions before character 'j' and 'o'.
      final Offset jPos = positionInRenderedParagraph(tester, 'jkl opq', 0);
      final Offset oPos = positionInRenderedParagraph(tester, 'jkl opq', 4);
      // Select from 'j' until 'o'.
      final TestGesture secondGesture = await tester.startGesture(jPos, kind: PointerDeviceKind.mouse);
      addTearDown(secondGesture.removePointer);
      await tester.pump();
      await secondGesture.moveTo(Offset.lerp(jPos, oPos, 0.5)!);
      await tester.pump();
      await secondGesture.moveTo(oPos);
      await secondGesture.up();
      await tester.pump();

      expect(selectableText, 'jkl opq');
      expect(selectedText, 'jkl ');
    });
  });

  group('Strikethrough', () {
    testWidgets('single word', (WidgetTester tester) async {
      const String data = '~~strikethrough~~';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectWidgetTypes(widgets, <Type>[MarkdownBody, Column, Wrap, Text, RichText]);
      expectTextStrings(widgets, <String>['strikethrough']);
    });
  });

  group('Strut style', () {
    testWidgets('paragraph rich text forces a consistent strut height across font weights', (
      WidgetTester tester,
    ) async {
      // A bold span should not change the paragraph line height. The builder
      // applies a forced strut height derived from the span's base style so
      // the line height is consistent regardless of font weight (see PR #130).
      const double paragraphFontSize = 17.0;
      final MarkdownStyleSheet styleSheet = MarkdownStyleSheet(
        p: const TextStyle(fontSize: paragraphFontSize, height: 1.5),
      );

      await tester.pumpWidget(boilerplate(MarkdownBody(data: 'normal **bold** text', styleSheet: styleSheet)));

      final Text text = tester.widget<Text>(find.byType(Text));
      expect(text.strutStyle, isNotNull);
      expect(text.strutStyle!.forceStrutHeight, isTrue);
      expect(text.strutStyle!.fontSize, paragraphFontSize);
      expect(text.strutStyle!.height, 1.5);
    });

    testWidgets('a stylesheet strutStyle replaces the derived strut for every block', (WidgetTester tester) async {
      // A caller-supplied strut is used verbatim, so mixed-language text can
      // set its own minimum line height instead of the one derived from each
      // block's text style (issue #65).
      const StrutStyle custom = StrutStyle(fontSize: 21, height: 2, leading: 4, forceStrutHeight: false);
      final MarkdownStyleSheet styleSheet = MarkdownStyleSheet(
        p: const TextStyle(fontSize: 17, height: 1.5),
        strutStyle: custom,
      );

      await tester.pumpWidget(boilerplate(MarkdownBody(data: '# Heading\n\nbody', styleSheet: styleSheet)));

      // The first Text is the header, the second is the paragraph body.
      final List<Text> texts = tester.widgetList<Text>(find.byType(Text)).toList();
      expect(texts, hasLength(2));
      expect(texts.first.strutStyle, custom);
      expect(texts.last.strutStyle, custom);
    });

    testWidgets('a supplied strut is relaxed for a block containing an inline widget', (WidgetTester tester) async {
      // The derived strut is never forced when a block holds a WidgetSpan,
      // because the widget may be taller than the strut (issue #89). A
      // caller-supplied strut must honour the same guard instead of clipping
      // the widget (issue #65).
      const StrutStyle custom = StrutStyle(fontSize: 21, height: 2, leading: 4, forceStrutHeight: true);
      final MarkdownStyleSheet styleSheet = MarkdownStyleSheet(strutStyle: custom);

      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'Before TALL after',
            styleSheet: styleSheet,
            inlineSyntaxes: <md.InlineSyntax>[_TallSyntax()],
            builders: <String, MarkdownElementBuilder>{'tall': _TallBuilder()},
          ),
        ),
      );

      final Text text = tester.widget<Text>(find.byType(Text).first);
      expect(text.strutStyle, isNotNull);
      expect(text.strutStyle!.forceStrutHeight, isFalse);
      // Everything else the caller supplied is kept.
      expect(text.strutStyle!.fontSize, 21);
      expect(text.strutStyle!.height, 2);
      expect(text.strutStyle!.leading, 4);
      expect(tester.takeException(), isNull);
    });

    testWidgets('header strut is derived from the header style, not the paragraph style', (WidgetTester tester) async {
      // Regression guard: _buildRichText is the generic rich-text builder used
      // for headers/blockquotes/list items as well as paragraphs. The strut
      // must follow each block's own style so a large header is not forced
      // down to the (smaller) paragraph size, which would clip the header.
      const double headerFontSize = 32.0;
      const double paragraphFontSize = 14.0;
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);
      final MarkdownStyleSheet styleSheet = MarkdownStyleSheet.fromTheme(theme).merge(
        MarkdownStyleSheet(
          h1: const TextStyle(fontSize: headerFontSize),
          p: const TextStyle(fontSize: paragraphFontSize),
        ),
      );

      await tester.pumpWidget(boilerplate(MarkdownBody(data: '# Heading\n\nbody', styleSheet: styleSheet)));

      // The first Text is the header, the second is the paragraph body.
      final List<Text> texts = tester.widgetList<Text>(find.byType(Text)).toList();
      expect(texts.length, 2);

      final Text headerText = texts.first;
      final Text bodyText = texts.last;

      expect(headerText.strutStyle, isNotNull);
      expect(headerText.strutStyle!.forceStrutHeight, isTrue);
      expect(headerText.strutStyle!.fontSize, headerFontSize);

      expect(bodyText.strutStyle, isNotNull);
      expect(bodyText.strutStyle!.fontSize, paragraphFontSize);

      // The header strut must be taller than the paragraph strut, otherwise
      // the header text would be vertically clipped.
      expect(headerText.strutStyle!.fontSize! > bodyText.strutStyle!.fontSize!, isTrue);
    });

    testWidgets('MarkdownBody can opt out of the forced strut height', (WidgetTester tester) async {
      // A custom font or hard line breaks can lay out differently under a
      // forced strut height, so callers can keep the strut as a minimum line
      // height instead (issue #89).
      const double paragraphFontSize = 17.0;
      final MarkdownStyleSheet styleSheet = MarkdownStyleSheet(
        p: const TextStyle(fontSize: paragraphFontSize, height: 1.5),
      );

      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: 'normal **bold** text', styleSheet: styleSheet, forceStrutHeight: false)),
      );

      final Text text = tester.widget<Text>(find.byType(Text));
      expect(text.strutStyle, isNotNull);
      expect(text.strutStyle!.forceStrutHeight, isFalse);
      expect(text.strutStyle!.fontSize, paragraphFontSize);
      expect(text.strutStyle!.height, 1.5);
    });

    testWidgets('Markdown forwards the forceStrutHeight opt-out', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Markdown(data: 'text', forceStrutHeight: false)));

      final Text text = tester.widget<Text>(find.byType(Text));
      expect(text.strutStyle, isNotNull);
      expect(text.strutStyle!.forceStrutHeight, isFalse);
    });

    testWidgets('changing forceStrutHeight re-parses the markdown', (WidgetTester tester) async {
      Widget build(bool forceStrutHeight) =>
          boilerplate(MarkdownBody(data: 'text', forceStrutHeight: forceStrutHeight));

      await tester.pumpWidget(build(true));
      expect(tester.widget<Text>(find.byType(Text)).strutStyle!.forceStrutHeight, isTrue);

      await tester.pumpWidget(build(false));
      expect(tester.widget<Text>(find.byType(Text)).strutStyle!.forceStrutHeight, isFalse);
    });

    testWidgets('opting out relaxes the strut and a mixed-size paragraph grows', (WidgetTester tester) async {
      // The flag exists for its layout effect, not for the value it passes
      // down: a paragraph whose `strong` run is larger than the base style is
      // taller when the strut is no longer forced. Uniform prose cannot show
      // this, because the strut already matches a single-size line.
      await tester.binding.setSurfaceSize(const Size(400, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      bool force = true;
      late StateSetter update;

      const String mixed =
          'Lead in **a much taller run of emphasis** and enough trailing prose to wrap onto another line.';
      final MarkdownStyleSheet mixedStyle = MarkdownStyleSheet(
        p: const TextStyle(fontSize: 16, height: 1.2),
        strong: const TextStyle(fontSize: 32, height: 1.2, fontWeight: FontWeight.bold),
      );

      await tester.pumpWidget(
        boilerplate(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              update = setState;
              return MarkdownBody(
                key: const ValueKey<String>('mixed'),
                data: mixed,
                styleSheet: mixedStyle,
                forceStrutHeight: force,
              );
            },
          ),
        ),
      );

      final Finder paragraph = find.byWidgetPredicate(
        (Widget w) => w is Text && (w.textSpan?.toPlainText() ?? '').startsWith('Lead in'),
      );
      expect(paragraph, findsOneWidget);
      expect(tester.widget<Text>(paragraph).strutStyle!.forceStrutHeight, isTrue);
      final double forcedHeight = tester.getSize(paragraph).height;

      update(() => force = false);
      await tester.pump();
      expect(tester.widget<Text>(paragraph).strutStyle!.forceStrutHeight, isFalse);
      expect(tester.getSize(paragraph).height, greaterThan(forcedHeight));

      update(() => force = true);
      await tester.pump();
      expect(tester.getSize(paragraph).height, forcedHeight);
      expect(tester.takeException(), isNull);
    });

    group('strut is forced only when the flag is on and the block has no WidgetSpan', () {
      final MarkdownStyleSheet style = MarkdownStyleSheet(p: const TextStyle(fontSize: 16, height: 1.2));
      const String plainData = 'Plain prose laid out across enough words to wrap onto another line.';
      const String tallData = 'Before TALL after with enough prose to wrap onto another line.';
      final List<md.InlineSyntax> tallSyntaxes = <md.InlineSyntax>[_TallSyntax()];
      final Map<String, MarkdownElementBuilder> tallBuilders = <String, MarkdownElementBuilder>{'tall': _TallBuilder()};

      StrutStyle strutStyleOf(WidgetTester tester, bool selectable) => selectable
          ? tester.widget<SelectableText>(find.byType(SelectableText).first).strutStyle!
          : tester.widget<Text>(find.byType(Text).first).strutStyle!;

      for (final bool force in <bool>[true, false]) {
        for (final bool tall in <bool>[false, true]) {
          for (final bool selectable in <bool>[false, true]) {
            for (final double scale in <double>[1, 2]) {
              testWidgets('force=$force widgetSpan=$tall selectable=$selectable scale=$scale', (
                WidgetTester tester,
              ) async {
                await tester.pumpWidget(
                  boilerplate(
                    MarkdownBody(
                      data: tall ? tallData : plainData,
                      selectable: selectable,
                      styleSheet: MarkdownStyleSheet(
                        p: const TextStyle(fontSize: 16, height: 1.2),
                        textScaler: TextScaler.linear(scale),
                      ),
                      forceStrutHeight: force,
                      inlineSyntaxes: tallSyntaxes,
                      builders: tallBuilders,
                    ),
                  ),
                );

                final StrutStyle strut = strutStyleOf(tester, selectable);
                // The strut still applies as a minimum line height either way.
                expect(strut.fontSize, 16);
                expect(strut.height, 1.2);
                expect(strut.forceStrutHeight, force && !tall);
                expect(tester.takeException(), isNull);
              });
            }
          }
        }
      }

      testWidgets('default flag with an inline widget present does not force the strut', (WidgetTester tester) async {
        await tester.pumpWidget(
          boilerplate(
            MarkdownBody(data: tallData, styleSheet: style, inlineSyntaxes: tallSyntaxes, builders: tallBuilders),
          ),
        );

        expect(const MarkdownBody(data: '').forceStrutHeight, isTrue);
        expect(strutStyleOf(tester, false).forceStrutHeight, isFalse);
        expect(tester.takeException(), isNull);
      });
    });
  });

  group('Code', () {
    // Regression for #29: a code block must reach the platform's monospace
    // font. `monospace` alone resolves on Android/Linux but not on Windows,
    // macOS or the CanvasKit renderer, where the text fell back to the body
    // font and rendered as ordinary (slightly smaller) text.
    testWidgets('code block and code span carry a cross-platform monospace fallback', (WidgetTester tester) async {
      const String data = 'Inline `code` span.\n\n```dart\nvoid main() {}\n```';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final List<TextSpan> codeSpans = <TextSpan>[];
      for (final RichText richText in tester.widgetList<RichText>(find.byType(RichText))) {
        void visit(InlineSpan span) {
          if (span is TextSpan) {
            if (span.style?.fontFamily == 'monospace') {
              codeSpans.add(span);
            }
            for (final InlineSpan child in span.children ?? const <InlineSpan>[]) {
              visit(child);
            }
          }
        }

        visit(richText.text);
      }

      // One span for the inline code and one for the fenced block. Select
      // them by text so future span-splitting changes do not fail this test
      // for reasons unrelated to the fallback behavior it guards.
      for (final String expectedText in <String>['code', 'void main() {}']) {
        final Iterable<TextSpan> matching = codeSpans.where(
          (TextSpan span) => (span.text ?? '').trim() == expectedText,
        );
        expect(
          matching,
          isNotEmpty,
          reason:
              'no monospace span for "$expectedText"; saw '
              '${codeSpans.map((TextSpan span) => span.text).toList()}',
        );
        for (final TextSpan span in matching) {
          expect(
            span.style!.fontFamilyFallback,
            containsAll(<String>['Menlo', 'Consolas', 'DejaVu Sans Mono', 'Liberation Mono', 'Courier New']),
          );
        }
      }
    });
  });
}

/// Inline syntax that renders a tall [WidgetSpan], so tests can put an inline
/// widget inside a prose block.
class _TallSyntax extends md.InlineSyntax {
  _TallSyntax() : super('TALL');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element.text('tall', ''));
    return true;
  }
}

class _TallBuilder extends MarkdownElementBuilder {
  @override
  Widget visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    return const Text.rich(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: SizedBox(key: ValueKey<String>('tall'), width: 24, height: 80),
      ),
    );
  }
}
