// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart' show kMinInteractiveDimension, SelectableText;
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('MarkdownBuilder tables', () {
    testWidgets('builds one TableRow per markdown row, each with its cells', (WidgetTester tester) async {
      const String data = '|H1|H2|\n|---|---|\n|a|b|\n|c|d|';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));

      final Table table = tester.widget<Table>(find.byType(Table));
      expect(table.children, hasLength(3));
      for (final TableRow row in table.children) {
        expect(row.children, hasLength(2));
      }
    });

    testWidgets('rows keep the header and alternating body decorations', (WidgetTester tester) async {
      const String data = '|H1|H2|\n|---|---|\n|a|b|\n|c|d|';
      const BoxDecoration head = BoxDecoration(color: Color(0xFF112233));
      const BoxDecoration body = BoxDecoration(color: Color(0xFF445566));
      final MarkdownStyleSheet sheet = MarkdownStyleSheet(tableHeadCellsDecoration: head, tableCellsDecoration: body);
      await tester.pumpWidget(boilerplate(MarkdownBody(data: data, styleSheet: sheet)));

      final Table table = tester.widget<Table>(find.byType(Table));
      expect(table.children[0].decoration, head);
      expect(table.children[1].decoration, isNull);
      expect(table.children[2].decoration, body);
    });
  });

  group('MarkdownBuilder media hooks', () {
    testWidgets('videoBuilder replaces a video link with its widget', (WidgetTester tester) async {
      final List<Uri> seen = <Uri>[];
      const Key videoKey = ValueKey<String>('video');
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[clip](https://example.com/clip.mp4 "a title")',
            videoBuilder: (Uri uri, String? title, String? alt) {
              seen.add(uri);
              expect(title, 'a title');
              expect(alt, 'clip');
              return const SizedBox(key: videoKey);
            },
          ),
        ),
      );

      expect(seen, <Uri>[Uri.parse('https://example.com/clip.mp4')]);
      expect(find.byKey(videoKey), findsOneWidget);
    });

    testWidgets('videoBuilder receives the alt text of a video image', (WidgetTester tester) async {
      final List<Uri> seen = <Uri>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '![alt](https://example.com/clip.webm)',
            videoBuilder: (Uri uri, String? title, String? alt) {
              seen.add(uri);
              expect(alt, 'alt');
              return const SizedBox();
            },
          ),
        ),
      );

      expect(seen, <Uri>[Uri.parse('https://example.com/clip.webm')]);
    });

    testWidgets('an image inside a video link builds one video, not two', (WidgetTester tester) async {
      int videos = 0;
      int images = 0;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[![alt](https://example.com/clip.mp4)](https://example.com/clip.mp4)',
            imageBuilder: (Uri uri, String? title, String? alt) {
              images += 1;
              return const SizedBox(width: 1, height: 1);
            },
            videoBuilder: (Uri uri, String? title, String? alt) {
              videos += 1;
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(videos, 1);
      expect(images, 1);
    });

    testWidgets('checkboxBuilder receives the checked state of task items', (WidgetTester tester) async {
      final List<bool> states = <bool>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- [ ] todo\n- [x] done',
            checkboxBuilder: (bool value) {
              states.add(value);
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(states, <bool>[false, true]);
    });
  });

  group('MarkdownBuilder mutation survivors', () {
    testWidgets('a custom block builder registers its tag and receives the before/after hooks', (
      WidgetTester tester,
    ) async {
      final List<String> events = <String>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'before @@hi@@ after',
            extensionSet: md.ExtensionSet.none,
            inlineSyntaxes: <md.InlineSyntax>[_SurvivorSyntax()],
            builders: <String, MarkdownElementBuilder>{'xsurvivor': _RecordingBlockBuilder(events)},
            paddingBuilders: <String, MarkdownPaddingBuilder>{'xsurvivor': _RecordingPaddingBuilder(events)},
          ),
        ),
      );

      // visitElementBefore on both builder maps, and the block-only
      // visitElementAfterWithContextAndChild path.
      expect(events, containsAll(<String>['builder-before', 'padding-before', 'builder-after-child']));
      // The tag registered itself as a block tag, so the anonymous text of the
      // block gets the padding declared for it.
      expect(
        find.byWidgetPredicate((Widget widget) => widget is Padding && widget.padding == const EdgeInsets.all(9)),
        findsOneWidget,
      );
    });

    testWidgets('a second list starts from a fresh indent stack', (WidgetTester tester) async {
      final List<int> nestLevels = <int>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- a\n\n- b',
            bulletBuilder: (MarkdownBulletParameters parameters) {
              nestLevels.add(parameters.nestLevel);
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(nestLevels, <int>[0, 0]);
    });

    testWidgets('list items use the requested cross axis alignment', (WidgetTester tester) async {
      for (final MarkdownListItemCrossAxisAlignment mode in MarkdownListItemCrossAxisAlignment.values) {
        // A fresh key forces a new element: the widget only re-parses when the
        // inputs it compares in didUpdateWidget change, and this one is not
        // among them.
        await tester.pumpWidget(
          boilerplate(MarkdownBody(key: UniqueKey(), data: '- a', listItemCrossAxisAlignment: mode)),
        );
        final Row row = tester.widget<Row>(find.ancestor(of: find.text('•'), matching: find.byType(Row)));
        expect(
          row.crossAxisAlignment,
          mode == MarkdownListItemCrossAxisAlignment.start ? CrossAxisAlignment.start : CrossAxisAlignment.baseline,
          reason: 'mode $mode',
        );
      }
    });

    testWidgets('a custom bullet keeps the fixed indent cell width', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- a',
            styleSheet: MarkdownStyleSheet(listBulletPadding: const EdgeInsets.only(left: 5, right: 4)),
            bulletBuilder: (MarkdownBulletParameters parameters) => const SizedBox(width: 3, height: 3),
          ),
        ),
      );

      // listIndent (24) + listBulletPadding.left (5) + right (4).
      expect(tester.widgetList<SizedBox>(find.byType(SizedBox)).map((SizedBox box) => box.width), contains(33.0));
    });

    testWidgets('the default bullet cell reserves the indent plus padding', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '- a',
            styleSheet: MarkdownStyleSheet(listBulletPadding: EdgeInsets.only(left: 5, right: 4)),
          ),
        ),
      );

      final Iterable<BoxConstraints> constraints = tester
          .widgetList<ConstrainedBox>(find.byType(ConstrainedBox))
          .map((ConstrainedBox box) => box.constraints);
      expect(constraints.map((BoxConstraints c) => c.minWidth), contains(33.0));
    });

    testWidgets('list padding applies to lists, not to paragraphs', (WidgetTester tester) async {
      const EdgeInsets listPadding = EdgeInsets.all(7);
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'para\n\n- item',
            styleSheet: MarkdownStyleSheet(listPadding: listPadding),
          ),
        ),
      );

      expect(
        find.byWidgetPredicate((Widget widget) => widget is Padding && widget.padding == listPadding),
        findsOneWidget,
      );
    });

    testWidgets('table column width is capped only for content-sized widths', (WidgetTester tester) async {
      const String data = '|a|b|\n|---|---|\n|1|2|';

      Future<TableColumnWidth> widthFor(TableColumnWidth column, double? max) async {
        await tester.pumpWidget(
          boilerplate(
            MarkdownBody(
              data: data,
              styleSheet: MarkdownStyleSheet(tableColumnWidth: column, tableMaxColumnWidth: max),
            ),
          ),
        );
        return tester.widget<Table>(find.byType(Table)).defaultColumnWidth;
      }

      expect(await widthFor(const FlexColumnWidth(), 100), isA<FlexColumnWidth>());
      expect(await widthFor(const FractionColumnWidth(0.5), 100), isA<FractionColumnWidth>());
      expect(await widthFor(const IntrinsicColumnWidth(), null), isA<IntrinsicColumnWidth>());
      final TableColumnWidth capped = await widthFor(const IntrinsicColumnWidth(), 100);
      expect(capped, isA<MinColumnWidth>());
      expect((capped as MinColumnWidth).a, isA<IntrinsicColumnWidth>());
      expect(capped.b, isA<FixedColumnWidth>());
    });

    testWidgets('a composite column scrolls only when every part is content-sized', (WidgetTester tester) async {
      const String data = '|a|b|\n|---|---|\n|1|2|';

      Future<bool> scrollsFor(TableColumnWidth column) async {
        await tester.pumpWidget(
          boilerplate(
            MarkdownBody(
              data: data,
              styleSheet: MarkdownStyleSheet(tableColumnWidth: column),
            ),
          ),
        );
        return find.byType(SingleChildScrollView).evaluate().isNotEmpty;
      }

      expect(await scrollsFor(const MinColumnWidth(IntrinsicColumnWidth(), FractionColumnWidth(0.5))), isFalse);
      expect(await scrollsFor(const MaxColumnWidth(IntrinsicColumnWidth(), FractionColumnWidth(0.5))), isFalse);
      expect(await scrollsFor(const MinColumnWidth(IntrinsicColumnWidth(), IntrinsicColumnWidth())), isTrue);
      expect(await scrollsFor(const MaxColumnWidth(IntrinsicColumnWidth(), IntrinsicColumnWidth())), isTrue);
    });

    testWidgets('a relative video target whose path starts with the dot still counts', (WidgetTester tester) async {
      final List<Uri> videos = <Uri>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[x](.mp4)',
            videoBuilder: (Uri uri, String? title, String? alt) {
              videos.add(uri);
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(videos, <Uri>[Uri.parse('.mp4')]);
    });

    testWidgets('a target without a dot is not a video even when its path names an extension', (
      WidgetTester tester,
    ) async {
      final List<Uri> videos = <Uri>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[x](mp4)',
            videoBuilder: (Uri uri, String? title, String? alt) {
              videos.add(uri);
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(videos, isEmpty);
    });

    testWidgets('imageBuilder receives the parsed uri, title and alt', (WidgetTester tester) async {
      final List<(Uri, String?, String?)> seen = <(Uri, String?, String?)>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '![alt](https://example.com/x.png "title")',
            imageBuilder: (Uri uri, String? title, String? alt) {
              seen.add((uri, title, alt));
              return const SizedBox(width: 1, height: 1);
            },
          ),
        ),
      );

      expect(seen, <(Uri, String?, String?)>[(Uri.parse('https://example.com/x.png'), 'title', 'alt')]);
    });

    testWidgets('an ordered list honours its start attribute', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '3. item')));

      expect(find.text('3.'), findsOneWidget);
    });

    testWidgets('an unknown container at the root flushes its inline state', (WidgetTester tester) async {
      // No builder is registered for the custom block's tag, so it takes the
      // inline path at the root: it leaves an inline behind that build() has
      // to flush before its final asserts.
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '{{x}}',
            extensionSet: md.ExtensionSet.none,
            blockSyntaxes: <md.BlockSyntax>[_UnknownContainerSyntax()],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('table header and body cells use their own text styles', (WidgetTester tester) async {
      const TextStyle head = TextStyle(color: Color(0xFFAA0000));
      const TextStyle body = TextStyle(color: Color(0xFF0000AA));
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '|h|\n|---|\n|b|',
            styleSheet: MarkdownStyleSheet(tableHead: head, tableBody: body),
          ),
        ),
      );

      final List<DefaultTextStyle> styles = tester
          .widgetList<DefaultTextStyle>(
            find.descendant(of: find.byType(TableCell), matching: find.byType(DefaultTextStyle)),
          )
          .toList();
      expect(styles.first.style.color, head.color);
      expect(styles.last.style.color, body.color);
    });

    testWidgets('a tappable link reserves the minimum target without anchor links', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[x](https://example.com)',
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) {},
          ),
        ),
      );

      expect(
        find.byWidgetPredicate(
          (Widget widget) => widget is ConstrainedBox && widget.constraints.minWidth == kMinInteractiveDimension,
        ),
        findsOneWidget,
      );
    });

    testWidgets('an inert link keeps its compact layout without anchor links', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '[x](https://example.com)', anchorLinks: false)));

      expect(
        find.byWidgetPredicate(
          (Widget widget) => widget is ConstrainedBox && widget.constraints.minWidth == kMinInteractiveDimension,
        ),
        findsNothing,
      );
    });

    testWidgets('a selectable block wires the selection callback when given', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            selectable: true,
            data: 'text',
            onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {},
          ),
        ),
      );

      final Iterable<SelectableText> texts = tester.widgetList<SelectableText>(find.byType(SelectableText));
      expect(texts.where((SelectableText text) => text.onSelectionChanged != null), isNotEmpty);
    });

    testWidgets('a tap at the end of a link does not read past the text', (WidgetTester tester) async {
      final List<MarkdownLink> taps = <MarkdownLink>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[link](https://example.com)',
            onTapLink: (String text, String? href, String title) => taps.add(MarkdownLink(text, href, title)),
          ),
        ),
      );

      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.byType(RichText).first);
      final Rect glyph = paragraph
          .getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 4))
          .last
          .toRect();
      // Just past the last glyph: the caret position there is the text length.
      // Just inside the last glyph's right edge: the caret there is the text
      // length (the position after the last character).
      final Offset target = Offset(glyph.right - 1, glyph.center.dy);
      expect(paragraph.getPositionForOffset(target).offset, paragraph.text.toPlainText().length);
      expect(paragraph.size.contains(target), isTrue);

      await tester.tapAt(paragraph.localToGlobal(target));
      await tester.pump();

      expect(taps, hasLength(1));
    });

    testWidgets('a tap at the start of a link does not read before the text', (WidgetTester tester) async {
      final List<MarkdownLink> taps = <MarkdownLink>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[link](https://example.com)',
            onTapLink: (String text, String? href, String title) => taps.add(MarkdownLink(text, href, title)),
          ),
        ),
      );

      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.byType(RichText).first);
      final Rect glyph = paragraph
          .getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 1))
          .first
          .toRect();
      final Offset target = Offset(glyph.left + 0.5, glyph.center.dy);
      expect(paragraph.getPositionForOffset(target).offset, 0);

      await tester.tapAt(paragraph.localToGlobal(target));
      await tester.pump();

      expect(taps, hasLength(1));
    });

    testWidgets('a selectable link widens into the gap after it', (WidgetTester tester) async {
      final List<MarkdownLink> taps = <MarkdownLink>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            selectable: true,
            data: 'prefix [x](https://example.com) suffix words here',
            onTapLink: (String text, String? href, String title) => taps.add(MarkdownLink(text, href, title)),
          ),
        ),
      );

      final RenderEditable editable = findRenderEditableWithText(tester, 'prefix x suffix words here');
      final Rect linkGlyph = editable
          .getBoxesForSelection(const TextSelection(baseOffset: 7, extentOffset: 8))
          .first
          .toRect();
      final Rect gap = editable
          .getBoxesForSelection(const TextSelection(baseOffset: 8, extentOffset: 9))
          .first
          .toRect();
      expect(gap.center.dx - linkGlyph.center.dx, lessThan(kMinInteractiveDimension / 2));

      await tester.tapAt(editable.localToGlobal(gap.center));
      await tester.pump();

      expect(taps, hasLength(1));
    });

    testWidgets('the closest overlapping link target wins the tap', (WidgetTester tester) async {
      final List<MarkdownLink> taps = <MarkdownLink>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'prefix text [aa](https://a.example) [bb](https://b.example) suffix words here',
            onTapLink: (String text, String? href, String title) => taps.add(MarkdownLink(text, href, title)),
          ),
        ),
      );

      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.byType(RichText).first);
      final int firstStart = paragraph.text.toPlainText().indexOf('aa');
      final Rect first = paragraph
          .getBoxesForSelection(TextSelection(baseOffset: firstStart, extentOffset: firstStart + 2))
          .first
          .toRect();
      final int secondStart = paragraph.text.toPlainText().indexOf('bb');
      final Rect second = paragraph
          .getBoxesForSelection(TextSelection(baseOffset: secondStart, extentOffset: secondStart + 2))
          .first
          .toRect();
      // On the space between both links: inside both widened targets, but
      // closest to the second link.
      final Offset target = Offset(first.center.dx + 22, second.center.dy);
      expect((first.center - target).distance, lessThan(kMinInteractiveDimension / 2));
      expect((second.center - target).distance, lessThan((first.center - target).distance));

      await tester.tapAt(paragraph.localToGlobal(target));
      await tester.pump();

      expect(taps, hasLength(1));
      expect(taps.single.destination, 'https://b.example');
    });
  });
}

class _UnknownContainerSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^\{\{x\}\}');

  @override
  md.Node? parse(md.BlockParser parser) {
    parser.advance();
    return md.Element('xunknown', <md.Node>[]);
  }
}

class _SurvivorSyntax extends md.InlineSyntax {
  _SurvivorSyntax() : super(r'@@(.*?)@@');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element('xsurvivor', <md.Node>[md.Text(match[1]!)]));
    return true;
  }
}

class _RecordingBlockBuilder extends MarkdownElementBuilder {
  _RecordingBlockBuilder(this.events);

  final List<String> events;

  @override
  bool isBlockElement() => true;

  @override
  void visitElementBefore(md.Element element) {
    events.add('builder-before');
  }

  @override
  Widget? visitText(md.Text text, TextStyle? preferredStyle) {
    return Text(text.text);
  }

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    events.add('builder-after');
    return null;
  }

  @override
  Widget? visitElementAfterWithContextAndChild(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
    Widget? child,
  ) {
    events.add('builder-after-child');
    return child;
  }
}

class _RecordingPaddingBuilder extends MarkdownPaddingBuilder {
  _RecordingPaddingBuilder(this.events);

  final List<String> events;

  @override
  void visitElementBefore(md.Element element) {
    events.add('padding-before');
  }

  @override
  EdgeInsets getPadding() => const EdgeInsets.all(9);
}
