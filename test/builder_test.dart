// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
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

  group('Builder mutation regressions', () {
    testWidgets('an ordered list honours its start attribute', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '5. five\n6. six\n')));

      final List<String> bullets = tester
          .widgetList<Text>(find.byType(Text))
          .map((Text text) => text.data ?? '')
          .where((String data) => RegExp(r'^\d+\.$').hasMatch(data))
          .toList();
      expect(bullets, <String>['5.', '6.']);
    });

    testWidgets('listItemCrossAxisAlignment start aligns the item row to the top', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(data: '* item\n', listItemCrossAxisAlignment: MarkdownListItemCrossAxisAlignment.start),
        ),
      );
      final Row row = tester.widget<Row>(
        find
            .byWidgetPredicate(
              (Widget widget) => widget is Row && widget.children.length == 2 && widget.children.last is Flexible,
            )
            .first,
      );
      expect(row.crossAxisAlignment, CrossAxisAlignment.start);
    });

    testWidgets('listItemCrossAxisAlignment baseline aligns the item row on the baseline', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(MarkdownBody(data: '* item\n')));
      final Row row = tester.widget<Row>(
        find
            .byWidgetPredicate(
              (Widget widget) => widget is Row && widget.children.length == 2 && widget.children.last is Flexible,
            )
            .first,
      );
      expect(row.crossAxisAlignment, CrossAxisAlignment.baseline);
    });

    testWidgets('the bullet cell reserves indent plus horizontal padding', (WidgetTester tester) async {
      const EdgeInsets bulletPadding = EdgeInsets.only(left: 7, right: 3);
      final MarkdownStyleSheet sheet = MarkdownStyleSheet(listIndent: 20, listBulletPadding: bulletPadding);

      await tester.pumpWidget(boilerplate(MarkdownBody(data: '* item\n', styleSheet: sheet)));
      final ConstrainedBox constrained = tester.widget<ConstrainedBox>(
        find.ancestor(of: find.text('•'), matching: find.byType(ConstrainedBox)).first,
      );
      expect(constrained.constraints.minWidth, 20 + 7 + 3);
    });

    testWidgets('a custom bullet cell reserves indent plus horizontal padding', (WidgetTester tester) async {
      const EdgeInsets bulletPadding = EdgeInsets.only(left: 7, right: 3);
      final MarkdownStyleSheet sheet = MarkdownStyleSheet(listIndent: 20, listBulletPadding: bulletPadding);

      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '* item\n',
            styleSheet: sheet,
            bulletBuilder: (MarkdownBulletParameters parameters) => const SizedBox(key: Key('marker')),
          ),
        ),
      );
      final SizedBox sized = tester.widget<SizedBox>(
        find.ancestor(of: find.byKey(const Key('marker')), matching: find.byType(SizedBox)).first,
      );
      expect(sized.width, 20 + 7 + 3);
    });

    testWidgets('listPadding wraps the list and not the paragraph', (WidgetTester tester) async {
      const EdgeInsets listPadding = EdgeInsets.only(left: 11);
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'text\n\n* item\n',
            styleSheet: MarkdownStyleSheet(listPadding: listPadding),
          ),
        ),
      );

      final Finder padding = find.byWidgetPredicate(
        (Widget widget) => widget is Padding && widget.padding == listPadding,
      );
      expect(padding, findsOneWidget);
      expect(find.descendant(of: padding, matching: find.text('item')), findsOneWidget);
    });

    testWidgets('a paragraph after a heading keeps its own alignment', (WidgetTester tester) async {
      final MarkdownStyleSheet sheet = MarkdownStyleSheet(h1Align: WrapAlignment.end, textAlign: WrapAlignment.start);
      await tester.pumpWidget(boilerplate(MarkdownBody(data: '# head\n\npara\n', styleSheet: sheet)));

      final List<WrapAlignment> alignments = tester
          .widgetList<Wrap>(find.byType(Wrap))
          .map((Wrap wrap) => wrap.alignment)
          .toList();
      expect(alignments, <WrapAlignment>[WrapAlignment.end, WrapAlignment.start]);
    });

    testWidgets('a flexible table column is never capped by tableMaxColumnWidth', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(MarkdownBody(data: '|H|\n|---|\n|a|', styleSheet: MarkdownStyleSheet(tableMaxColumnWidth: 100))),
      );

      final Table flexible = tester.widget<Table>(find.byType(Table));
      expect(flexible.defaultColumnWidth, isA<FlexColumnWidth>());
    });

    testWidgets('a fractional table column is never capped by tableMaxColumnWidth', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '|H|\n|---|\n|a|',
            styleSheet: MarkdownStyleSheet(tableMaxColumnWidth: 100, tableColumnWidth: const FractionColumnWidth(0.5)),
          ),
        ),
      );

      final Table fractional = tester.widget<Table>(find.byType(Table));
      expect(fractional.defaultColumnWidth, isA<FractionColumnWidth>());
    });

    testWidgets('a composite table column scrolls only when every part is content-sized', (WidgetTester tester) async {
      Future<bool> scrolls(TableColumnWidth width) async {
        await tester.pumpWidget(
          boilerplate(
            MarkdownBody(
              data: '|H|\n|---|\n|a|',
              styleSheet: MarkdownStyleSheet(tableColumnWidth: width),
            ),
          ),
        );
        return find
            .byWidgetPredicate(
              (Widget widget) => widget is SingleChildScrollView && widget.scrollDirection == Axis.horizontal,
            )
            .evaluate()
            .isNotEmpty;
      }

      expect(await scrolls(const MinColumnWidth(FixedColumnWidth(100), FlexColumnWidth())), isFalse);
      expect(await scrolls(const MinColumnWidth(FixedColumnWidth(100), FixedColumnWidth(50))), isTrue);
      expect(await scrolls(const MaxColumnWidth(FixedColumnWidth(100), FlexColumnWidth())), isFalse);
      expect(await scrolls(const MaxColumnWidth(FixedColumnWidth(100), FixedColumnWidth(50))), isTrue);
    });

    testWidgets('a link ending in a video extension reaches videoBuilder', (WidgetTester tester) async {
      final List<Uri> built = <Uri>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[clip](https://example.com/media/clip.mp4)',
            videoBuilder: (Uri uri, String? title, String? alt) {
              built.add(uri);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(built.single.path, '/media/clip.mp4');
    });

    testWidgets('a non-video link never reaches videoBuilder', (WidgetTester tester) async {
      final List<Uri> built = <Uri>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[doc](https://example.com/file.txt)',
            videoBuilder: (Uri uri, String? title, String? alt) {
              built.add(uri);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(built, isEmpty);
    });

    testWidgets('a video extension before the first dot still counts', (WidgetTester tester) async {
      final List<Uri> built = <Uri>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[clip](.mp4)',
            videoBuilder: (Uri uri, String? title, String? alt) {
              built.add(uri);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(built.single.path, '.mp4');
    });

    testWidgets('header cells use tableHead and body cells tableBody', (WidgetTester tester) async {
      const TextStyle head = TextStyle(fontSize: 30);
      const TextStyle body = TextStyle(fontSize: 10);
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '|H|\n|---|\n|a|',
            styleSheet: MarkdownStyleSheet(tableHead: head, tableBody: body),
          ),
        ),
      );

      // The cell style is merged with the theme, so compare the font sizes
      // that only tableHead/tableBody can supply, in cell order.
      final List<double?> sizes = tester
          .widgetList<DefaultTextStyle>(find.byType(DefaultTextStyle))
          .map((DefaultTextStyle style) => style.style.fontSize)
          .where((double? size) => size == head.fontSize || size == body.fontSize)
          .toList();
      expect(sizes, <double?>[head.fontSize, body.fontSize]);
    });

    testWidgets('onSelectionChanged reaches the selectable text', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'hello',
            selectable: true,
            onSelectionChanged: (String? text, TextSelection selection, SelectionChangedCause? cause) {},
          ),
        ),
      );

      final SelectableText selectable = tester.widget<SelectableText>(find.byType(SelectableText));
      expect(selectable.onSelectionChanged, isNotNull);
    });

    testWidgets('a tappable link reserves the minimum interactive target', (WidgetTester tester) async {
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
          (Widget widget) =>
              widget is ConstrainedBox &&
              widget.constraints.minWidth == kMinInteractiveDimension &&
              widget.constraints.minHeight == kMinInteractiveDimension,
        ),
        findsOneWidget,
      );
    });

    testWidgets('a link without any tap affordance does not crash the build', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '[x](https://example.com)', anchorLinks: false)));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(boilerplate(const MarkdownBody(data: '[x](#fragment)')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('imageBuilder receives uri, title and alt in order', (WidgetTester tester) async {
      Uri? seenUri;
      String? seenTitle;
      String? seenAlt;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '![the alt](https://example.com/a.png "the title")',
            imageBuilder: (Uri uri, String? title, String? alt) {
              seenUri = uri;
              seenTitle = title;
              seenAlt = alt;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(seenUri, Uri.parse('https://example.com/a.png'));
      expect(seenTitle, 'the title');
      expect(seenAlt, 'the alt');
    });

    testWidgets('custom and padding builders both see visitElementBefore', (WidgetTester tester) async {
      final _RecordingBuilder builder = _RecordingBuilder();
      final _RecordingPaddingBuilder paddingBuilder = _RecordingPaddingBuilder();
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '*hi*',
            builders: <String, MarkdownElementBuilder>{'em': builder},
            paddingBuilders: <String, MarkdownPaddingBuilder>{'em': paddingBuilder},
          ),
        ),
      );

      expect(builder.before, 1);
      expect(paddingBuilder.before, 1);
    });
  });

  group('Link tap target geometry', () {
    Rect glyphRect(WidgetTester tester, String needle) {
      final Iterable<RenderObject> objects = tester.allRenderObjects;
      final RenderBox box =
          (objects.whereType<RenderEditable>().firstOrNull ?? objects.whereType<RenderParagraph>().first) as RenderBox;
      final String plain = switch (box) {
        RenderEditable() => box.plainText,
        RenderParagraph() => box.text.toPlainText(includeSemanticsLabels: false),
        _ => throw StateError('not a text render object: $box'),
      };
      final int start = plain.indexOf(needle);
      expect(start, isNonNegative, reason: 'needle "$needle" not in "$plain"');
      final TextSelection selection = TextSelection(baseOffset: start, extentOffset: start + needle.length);
      final List<TextBox> boxes = switch (box) {
        RenderEditable() => box.getBoxesForSelection(selection).toList(),
        RenderParagraph() => box.getBoxesForSelection(selection),
        _ => const <TextBox>[],
      };
      expect(boxes, isNotEmpty);
      return boxes.first.toRect().shift(box.localToGlobal(Offset.zero));
    }

    Rect charRect(WidgetTester tester, String needle, int index) {
      final Iterable<RenderObject> objects = tester.allRenderObjects;
      final RenderBox box =
          (objects.whereType<RenderEditable>().firstOrNull ?? objects.whereType<RenderParagraph>().first) as RenderBox;
      final String plain = switch (box) {
        RenderEditable() => box.plainText,
        RenderParagraph() => box.text.toPlainText(includeSemanticsLabels: false),
        _ => throw StateError('not a text render object: $box'),
      };
      final int start = plain.indexOf(needle) + index;
      final TextSelection selection = TextSelection(baseOffset: start, extentOffset: start + 1);
      final List<TextBox> boxes = switch (box) {
        RenderEditable() => box.getBoxesForSelection(selection).toList(),
        RenderParagraph() => box.getBoxesForSelection(selection),
        _ => const <TextBox>[],
      };
      expect(boxes, isNotEmpty);
      return boxes.first.toRect().shift(box.localToGlobal(Offset.zero));
    }

    testWidgets('a tap in the empty space beside a link reaches the link', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          SizedBox(
            width: 220,
            child: MarkdownBody(
              data: 'abcabcabc [zz](https://example.com) and a long trailing run of words so the paragraph wraps onto several lines',
              anchorLinks: false,
              onTapLink: (String text, String? href, String title) {
                tapped = href;
              },
            ),
          ),
        ),
      );

      final Rect glyph = glyphRect(tester, 'zz');
      await tester.tapAt(Offset(glyph.right + 6, glyph.center.dy));
      expect(tapped, 'https://example.com');
    });

    testWidgets('a tap below a link stays inside its minimum target', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          SizedBox(
            width: 220,
            child: MarkdownBody(
              data: 'abcabcabc [zz](https://example.com) and a long trailing run of words so the paragraph wraps onto several lines',
              anchorLinks: false,
              onTapLink: (String text, String? href, String title) {
                tapped = href;
              },
            ),
          ),
        ),
      );

      final Rect glyph = glyphRect(tester, 'zz');
      await tester.tapAt(Offset(glyph.right + 6, glyph.center.dy + 10));
      expect(tapped, 'https://example.com');
    });

    testWidgets('a selectable link answers taps in the padding around it', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          SizedBox(
            width: 220,
            child: MarkdownBody(
              data: 'abcabcabc [zz](https://example.com) and a long trailing run of words so the paragraph wraps onto several lines',
              anchorLinks: false,
              selectable: true,
              onTapLink: (String text, String? href, String title) {
                tapped = href;
              },
            ),
          ),
        ),
      );

      final Rect glyph = glyphRect(tester, 'zz');
      await tester.tapAt(Offset(glyph.right + 6, glyph.center.dy));
      expect(tapped, 'https://example.com');
    });

    testWidgets('a tap on plain glyphs beside a link does not trigger the link', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[l](https://example.com)plain text right after the link',
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) {
              tapped = href;
            },
          ),
        ),
      );

      final Rect glyph = glyphRect(tester, 'plain');
      await tester.tapAt(Offset(glyph.left + 3, glyph.center.dy));
      expect(tapped, isNull);
    });

    testWidgets('a second link answers taps at its own position', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[a](https://first.example) and [bb](https://second.example) trailing words after',
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) {
              tapped = href;
            },
          ),
        ),
      );

      final Rect glyph = glyphRect(tester, 'bb');
      await tester.tapAt(Offset(glyph.right + 6, glyph.center.dy));
      expect(tapped, 'https://second.example');
    });

    testWidgets('the nearest of two overlapping link targets wins', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[aa](https://first.example) [bb](https://second.example)',
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) {
              tapped = href;
            },
          ),
        ),
      );

      final Rect first = glyphRect(tester, 'aa');
      final Rect second = glyphRect(tester, 'bb');
      // Between the two links, closer to the second one, on the blank space.
      final double x = (first.right + second.left) / 2 + 2;
      await tester.tapAt(Offset(x, second.center.dy));
      expect(tapped, 'https://second.example');
    });

    testWidgets('a tap past the end of the text stays in bounds', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          SizedBox(
            width: 160,
            child: MarkdownBody(
              data: '[zz](https://example.com) and enough trailing words to wrap onto a short last line',
              anchorLinks: false,
              onTapLink: (String text, String? href, String title) {},
            ),
          ),
        ),
      );

      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.byType(RichText).first);
      final Offset origin = paragraph.localToGlobal(Offset.zero);
      final Offset point = Offset(paragraph.size.width - 2, paragraph.size.height - 2);
      final String plain = paragraph.text.toPlainText(includeSemanticsLabels: false);
      // The point is past the last glyph of the short last line, so the caret
      // position is the text length itself: the two neighbour candidates are
      // then `plain.length` and `plain.length - 1`.
      expect(paragraph.getPositionForOffset(point).offset, plain.length);
      await tester.tapAt(origin + point);
    });

    testWidgets('the target is clamped to the right edge of the text', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'abc  [zz](https://example.com)',
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) {
              tapped = href;
            },
          ),
        ),
      );

      final Rect glyph = glyphRect(tester, 'zz');
      await tester.tapAt(Offset(glyph.left - 18, glyph.center.dy));
      expect(tapped, 'https://example.com');
    });

    testWidgets('the widened target keeps the glyph width and height', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[aaaa aaaa aaaa aaaa](https://example.com)',
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) {
              tapped = href;
            },
          ),
        ),
      );

      final Rect glyph = glyphRect(tester, 'aaaa aaaa aaaa aaaa');
      // A space inside the link, well past the first 48 logical pixels.
      await tester.tapAt(Offset(glyph.left + 60, glyph.center.dy));
      expect(tapped, 'https://example.com');
    });

    testWidgets('the widened target is centred on a middle line', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '${'word ' * 10}[aa   aa](https://example.com) ${'word ' * 10}',
            styleSheet: MarkdownStyleSheet(p: const TextStyle(fontSize: 40)),
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) {
              tapped = href;
            },
          ),
        ),
      );

      final Rect space = charRect(tester, 'aa   aa', 3);
      // 10px above the space's centre: still inside the centred minimum
      // target, and never on a painted glyph.
      await tester.tapAt(Offset(space.center.dx, space.center.dy - 10));
      expect(tapped, 'https://example.com');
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

}

class _RecordingBuilder extends MarkdownElementBuilder {
  int before = 0;

  @override
  void visitElementBefore(md.Element element) {
    before += 1;
  }
}

class _RecordingPaddingBuilder extends MarkdownPaddingBuilder {
  int before = 0;

  @override
  void visitElementBefore(md.Element element) {
    before += 1;
  }
}
