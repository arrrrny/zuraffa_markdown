// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:zuraffa_markdown/src/_functions_io.dart';

import 'utils.dart';

void main() {
  defineTests();
  defineSplitFacadeWiring();
  defineSpanMerge195();
  defineIssue193Guards();
}

// Facade pairing test for the builder.dart root: added with the split
// (762f2c7) so the facade has a same-commit paired test. A mixed document
// (heading + paragraph + table) must still render through the facade.
void defineSplitFacadeWiring() {
  group('builder facade after split', () {
    testWidgets('mixed document still renders through the facade', (WidgetTester tester) async {
      const String data = '# Title\n\nA plain sentence.\n\n| Head1 | Head2 |\n|---|---|\n| Cell1 | Cell2 |';
      await tester.pumpWidget(boilerplate(const MarkdownBody(data: data)));
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('A plain sentence.'), findsOneWidget);
      expect(find.text('Head1'), findsOneWidget);
      expect(find.text('Head2'), findsOneWidget);
      expect(find.text('Cell1'), findsOneWidget);
      expect(find.text('Cell2'), findsOneWidget);
    });
  });
}

void defineTests() {
  group('extractTextFromElement null coalescing', () {
    test('a nested empty element with attributes contributes no "null"', () {
      final builder = _newExtractTextBuilder();
      final result = builder.extractTextFromElement(
        md.Element(
          'a',
          <md.Node>[
            md.Text('foo '),
            md.Element('a', <md.Node>[], <String, String>{'href': 'https://x.test'}),
          ],
          <String, String>{'href': 'https://y.test'},
        ),
      );
      expect(result, 'foo ');
    });

    test('a top-level empty anchor without alt still returns null', () {
      final builder = _newExtractTextBuilder();
      final result = builder.extractTextFromElement(
        md.Element('a', <md.Node>[], <String, String>{'href': 'https://y.test'}),
      );
      expect(result, isNull);
    });
  });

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

  group('MarkdownBuilder nested tables (#192)', () {
    testWidgets('a nested table builds and renders without StateError (#192)', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Center(child: SizedBox.shrink())));
      final BuildContext context = tester.element(find.byType(Center));
      // Two tables on the `_tables` stack: an outer table whose first cell
      // contains an inner table, plus a side cell so the outer row stays
      // non-empty. The inner `tr` used to read `_tables.single` on a
      // two-element stack and threw StateError: Bad state: Too many elements;
      // the fix reads `_tables.last`.
      //
      // NOTE: the inner table's cell is emitted into the outer row — fixed by
      // #226, which keeps the cell frame open while a nested block closes and
      // routes the nested block into that cell. The side cell keeps the outer
      // row valid independently; the nested-cell rendering itself is pinned by
      // the #226 regression tests.
      final md.Element innerTable = md.Element('table', <md.Node>[
        md.Element('tr', <md.Node>[
          md.Element('td', <md.Node>[md.Text('inner')]),
        ]),
      ]);
      final md.Element outerTable = md.Element('table', <md.Node>[
        md.Element('tr', <md.Node>[
          md.Element('td', <md.Node>[innerTable]),
          md.Element('td', <md.Node>[md.Text('side')]),
        ]),
      ]);
      // Reuses the file's production-default direct-AST builder helper and
      // renders the result; on unfixed code this throws StateError at the
      // inner `tr`, so the test fails without the fix.
      final List<Widget> widgets = _buildIssue193Nodes(context, <md.Node>[outerTable]);
      await tester.pumpWidget(boilerplate(Column(children: widgets)));
      await tester.pump();
      expect(find.text('side'), findsOneWidget);
    });
  });

  group('MarkdownBuilder nested table in a td (#226)', () {
    testWidgets('a table nested in a td renders its inner text and preserves the outer cell (#226)', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(boilerplate(const Center(child: SizedBox.shrink())));
      final BuildContext context = tester.element(find.byType(Center));
      // A nested table inside a td used to drop the outer cell: the nested
      // block flushed and cleared the `_inlines` stack, so the outer `td` close
      // hit the close_ops.dart:157 early return and never emitted the cell,
      // leaving the row empty (FlutterError) or losing the nested text.
      final md.Element innerTable = md.Element('table', <md.Node>[
        md.Element('tr', <md.Node>[
          md.Element('td', <md.Node>[md.Text('inner')]),
        ]),
      ]);
      final md.Element outerTable = md.Element('table', <md.Node>[
        md.Element('tr', <md.Node>[
          md.Element('td', <md.Node>[innerTable]),
          md.Element('td', <md.Node>[md.Text('side')]),
        ]),
      ]);
      final List<Widget> widgets = _buildIssue193Nodes(context, <md.Node>[outerTable]);
      await tester.pumpWidget(boilerplate(Column(children: widgets)));
      await tester.pump();
      expect(find.text('inner'), findsOneWidget);
      expect(find.text('side'), findsOneWidget);
    });

    testWidgets('a single-cell row whose only cell nests a table does not build an empty row (#226)', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(boilerplate(const Center(child: SizedBox.shrink())));
      final BuildContext context = tester.element(find.byType(Center));
      final md.Element innerTable = md.Element('table', <md.Node>[
        md.Element('tr', <md.Node>[
          md.Element('td', <md.Node>[md.Text('inner')]),
        ]),
      ]);
      final md.Element outerTable = md.Element('table', <md.Node>[
        md.Element('tr', <md.Node>[
          md.Element('td', <md.Node>[innerTable]),
        ]),
      ]);
      final List<Widget> widgets = _buildIssue193Nodes(context, <md.Node>[outerTable]);
      await tester.pumpWidget(boilerplate(Column(children: widgets)));
      await tester.pump();
      expect(find.text('inner'), findsOneWidget);
    });

    testWidgets('a nested table in a th cell renders its inner text (#226)', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Center(child: SizedBox.shrink())));
      final BuildContext context = tester.element(find.byType(Center));
      // The header cell (th) is a table cell like td: a nested block used to be
      // dropped the same way. Guards the th branch of the cell-frame fix.
      final md.Element innerTable = md.Element('table', <md.Node>[
        md.Element('tr', <md.Node>[
          md.Element('td', <md.Node>[md.Text('inner')]),
        ]),
      ]);
      final md.Element outerTable = md.Element('table', <md.Node>[
        md.Element('tr', <md.Node>[
          md.Element('th', <md.Node>[innerTable]),
        ]),
      ]);
      final List<Widget> widgets = _buildIssue193Nodes(context, <md.Node>[outerTable]);
      await tester.pumpWidget(boilerplate(Column(children: widgets)));
      await tester.pump();
      expect(find.text('inner'), findsOneWidget);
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
    (RenderBox, String) textBox(WidgetTester tester) {
      final Iterable<RenderObject> objects = tester.allRenderObjects;
      final RenderBox box =
          (objects.whereType<RenderEditable>().firstOrNull ?? objects.whereType<RenderParagraph>().first) as RenderBox;
      final String plain = switch (box) {
        RenderEditable() => box.plainText,
        RenderParagraph() => box.text.toPlainText(includeSemanticsLabels: false),
        _ => throw StateError('not a text render object: $box'),
      };
      return (box, plain);
    }

    Rect glyphRect(WidgetTester tester, String needle) {
      final (RenderBox box, String plain) = textBox(tester);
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
      final (RenderBox box, String plain) = textBox(tester);
      final int needleStart = plain.indexOf(needle);
      expect(needleStart, isNonNegative, reason: 'needle "$needle" not in "$plain"');
      final int start = needleStart + index;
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
            paddingBuilders: <String, MarkdownPaddingBuilder>{'xsurvivor': _EventRecordingPaddingBuilder(events)},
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

    testWidgets('an unknown container at the root clears the current block tag', (WidgetTester tester) async {
      // The alert's `div` is the first element visited, so it becomes the
      // current block tag. A later heading must still take its own alignment
      // from the style sheet instead of falling back to the div default.
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '> [!NOTE]\n> alert body\n\n# Heading',
            extensionSet: md.ExtensionSet.gitHubWeb,
            styleSheet: MarkdownStyleSheet(h1Align: WrapAlignment.end),
          ),
        ),
      );

      final RichText heading = tester
          .widgetList<RichText>(find.byType(RichText))
          .firstWhere((RichText text) => text.text.toPlainText().contains('Heading'));
      expect(heading.textAlign, TextAlign.end);
    });

    testWidgets('a closed block clears the current block tag for the next block', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'paragraph\n\n# Heading',
            styleSheet: MarkdownStyleSheet(h1Align: WrapAlignment.end),
          ),
        ),
      );

      final RichText heading = tester
          .widgetList<RichText>(find.byType(RichText))
          .firstWhere((RichText text) => text.text.toPlainText().contains('Heading'));
      expect(heading.textAlign, TextAlign.end);
    });

    testWidgets('a link after an inline widget keeps its widened target', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'prefix ![i](https://example.com/x.png) [zz](https://example.com) words after it',
            anchorLinks: false,
            imageBuilder: (Uri uri, String? title, String? alt) => const SizedBox(width: 10, height: 10),
            onTapLink: (String text, String? href, String title) {
              tapped = href;
            },
          ),
        ),
      );

      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.byType(RichText).first);
      final String plain = paragraph.text.toPlainText(includeSemanticsLabels: false);
      final int start = plain.indexOf('zz');
      expect(start, isNonNegative);
      final Rect glyph = paragraph
          .getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: start + 2))
          .first
          .toRect();
      // Empty space beside the link glyphs: only the widened target claims it.
      await tester.tapAt(paragraph.localToGlobal(Offset(glyph.right + 6, glyph.center.dy)));
      await tester.pump();
      expect(tapped, 'https://example.com');
    });

    testWidgets('a selectable link does not claim a plain glyph beside it', (WidgetTester tester) async {
      final List<MarkdownLink> taps = <MarkdownLink>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            selectable: true,
            data: '[l](https://example.com)plain text after',
            onTapLink: (String text, String? href, String title) => taps.add(MarkdownLink(text, href, title)),
          ),
        ),
      );

      final RenderEditable editable = findRenderEditableWithText(tester, 'lplain text after');
      final Rect link = editable
          .getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 1))
          .first
          .toRect();
      final Rect next = editable
          .getBoxesForSelection(const TextSelection(baseOffset: 1, extentOffset: 2))
          .first
          .toRect();
      expect((next.center.dx - link.center.dx).abs(), lessThan(kMinInteractiveDimension / 2));

      await tester.tapAt(editable.localToGlobal(next.center));
      await tester.pump();

      expect(taps, isEmpty);
    });

    testWidgets('a link target stays centred above its glyph line', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'line one\nline two\nline three\nline four [aa   aa](https://example.com)\nline six\nline seven\nline eight',
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) {
              tapped = href;
            },
          ),
        ),
      );

      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.byType(RichText).first);
      final String plain = paragraph.text.toPlainText(includeSemanticsLabels: false);
      final int spaceStart = plain.indexOf('aa   aa') + 3;
      final Rect space = paragraph
          .getBoxesForSelection(TextSelection(baseOffset: spaceStart, extentOffset: spaceStart + 1))
          .first
          .toRect();
      // 20px above the space's centre: inside the 48px target centred on the
      // glyph line, never on a painted glyph.
      await tester.tapAt(paragraph.localToGlobal(Offset(space.center.dx, space.center.dy - 20)));
      await tester.pump();
      expect(tapped, 'https://example.com');
    });

    testWidgets('a link target near the bottom stays inside the text bounds', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'line one\nline two\nline three\nline four\nline five\nline six\nline seven [aa   aa](https://example.com)',
            styleSheet: MarkdownStyleSheet(p: const TextStyle(fontSize: 20)),
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) {
              tapped = href;
            },
          ),
        ),
      );

      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.byType(RichText).first);
      final String plain = paragraph.text.toPlainText(includeSemanticsLabels: false);
      final int spaceStart = plain.indexOf('aa   aa') + 3;
      final Rect space = paragraph
          .getBoxesForSelection(TextSelection(baseOffset: spaceStart, extentOffset: spaceStart + 1))
          .first
          .toRect();
      // The last line's target is clamped to the bottom of the text: the
      // probe is 10px below the clamped top (bottom - 48), still inside the
      // clamped target and above where an unclamped target would start.
      final double probeY = paragraph.size.height - 38;
      expect(probeY, greaterThanOrEqualTo(space.center.dy - 34));
      await tester.tapAt(paragraph.localToGlobal(Offset(space.center.dx, probeY)));
      await tester.pump();
      expect(tapped, 'https://example.com');
    });

    testWidgets('a selectable link target follows the editable scroll offset', (WidgetTester tester) async {
      final List<MarkdownLink> taps = <MarkdownLink>[];
      await tester.pumpWidget(
        boilerplate(
          SizedBox(
            width: 240,
            child: MarkdownBody(
              selectable: true,
              maxLines: 3,
              data: 'line one\nline two  [zz](https://example.com)  more words\nline three\nline four\nline five',
              onTapLink: (String text, String? href, String title) => taps.add(MarkdownLink(text, href, title)),
            ),
          ),
        ),
      );

      final RenderEditable editable = tester.allRenderObjects.whereType<RenderEditable>().first;
      final String plain = editable.plainText;
      final int start = plain.indexOf('zz');
      final Rect before = editable
          .getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: start + 2))
          .first
          .toRect();

      // Tap once on the link's widened target so the glyph-box cache fills at
      // the initial editable offset.
      await tester.tapAt(editable.localToGlobal(Offset(before.right + 5, before.center.dy)));
      await tester.pump();
      expect(taps, isNotEmpty);

      // Scroll the editable itself; the cached glyph boxes are now stale.
      editable.offset.jumpTo(12);
      await tester.pump();
      taps.clear();

      final Rect after = editable
          .getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: start + 2))
          .first
          .toRect();
      expect((after.center.dy - before.center.dy).abs(), greaterThan(1));
      await tester.tapAt(editable.localToGlobal(Offset(after.right + 5, after.center.dy)));
      await tester.pump();
      expect(taps, hasLength(1));
    });
  });

  group('MarkdownBuilder sparse style sheet', () {
    testWidgets('renders every block type with a bare MarkdownStyleSheet() without throwing', (
      WidgetTester tester,
    ) async {
      const String data = '''
# H1
## H2
### H3
#### H4
##### H5
###### H6

A plain paragraph.

- item one
- item two

1. first
2. second

- [ ] todo
- [x] done

> a quote

| TH1 | TH2 |
| --- | --- |
| cell-a | cell-b |
''';
      List<Widget>? built;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              final doc = md.Document(extensionSet: md.ExtensionSet.gitHubFlavored);
              final nodes = doc.parseLines(data.split('\n'));
              final builder = MarkdownBuilder(
                delegate: _SparseSheetDelegate(context),
                selectable: false,
                styleSheet: MarkdownStyleSheet(),
                imageDirectory: null,
                imageBuilder: null,
                checkboxBuilder: null,
                bulletBuilder: null,
                builders: <String, MarkdownElementBuilder>{},
                paddingBuilders: <String, MarkdownPaddingBuilder>{},
                listItemCrossAxisAlignment: MarkdownListItemCrossAxisAlignment.baseline,
              );
              built = builder.build(nodes);
              return SingleChildScrollView(child: Column(children: built!));
            },
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(built, isNotNull);
      expect(find.text('H1'), findsOneWidget);
      expect(find.text('H6'), findsOneWidget);
      expect(find.text('item one'), findsOneWidget);
      expect(find.text('first'), findsOneWidget);
      expect(find.text('todo'), findsOneWidget);
      expect(find.text('a quote'), findsOneWidget);
      expect(find.text('TH1'), findsOneWidget);
      expect(find.text('cell-b'), findsOneWidget);
    });
  });

  group('MarkdownBuilder global block-tag isolation', () {
    testWidgets('a custom block builder does not pollute unrelated Markdown widgets', (WidgetTester tester) async {
      // First widget: registers 'em' as a block element through a custom
      // builder — the code this task fixes appended it to the module-level
      // list and never removed it.
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'before *em* after',
            builders: <String, MarkdownElementBuilder>{'em': _EmptyBlockBuilder()},
          ),
        ),
      );

      // Second widget: unrelated, no builders, distinct key — it must not
      // inherit the block promotion the first widget leaked.
      await tester.pumpWidget(
        boilerplate(MarkdownBody(key: const ValueKey<String>('second'), data: 'before *em* after')),
      );

      // With the fix the second widget is one paragraph: a single RichText
      // whose plain text keeps the inline emphasis.
      final richTextFinder = find.descendant(of: find.byType(MarkdownBody), matching: find.byType(RichText));
      expect(richTextFinder, findsOneWidget);
      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(richTextFinder);
      expect(paragraph.text.toPlainText(includeSemanticsLabels: false), 'before em after');
    });

    testWidgets('negative control: a custom block builder still treats em as a block element in its own widget', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: 'before *em* after',
            builders: <String, MarkdownElementBuilder>{'em': _EmptyBlockBuilder()},
          ),
        ),
      );

      // The custom builder still rendered the em element inside its own widget.
      expect(find.text('EM-BLOCK'), findsOneWidget);
      // And the tag was still treated as a block element: the paragraph is
      // split into three blocks around it, so the marker is its own block
      // rather than one inline run with the surrounding text
      // ("before " / "EM-BLOCK" / " after").
      final richTextFinder = find.descendant(of: find.byType(MarkdownBody), matching: find.byType(RichText));
      expect(richTextFinder, findsNWidgets(3));
    });
  });
  group('linked image with a non-TapGestureRecognizer link recognizer', () {
    testWidgets('builds without casting the link recognizer', (WidgetTester tester) async {
      final LongPressGestureRecognizer recognizer = LongPressGestureRecognizer();
      addTearDown(recognizer.dispose);

      late List<Widget> built = <Widget>[];
      await tester.pumpWidget(
        Builder(
          builder: (BuildContext ctx) {
            // Mirror what the Markdown widget does: a theme-derived fallback
            // sheet merged with an empty override, so the paddings the layout
            // path dereferences are non-null.
            final MarkdownStyleSheet styleSheet = MarkdownStyleSheet.fromTheme(Theme.of(ctx))
                .merge(MarkdownStyleSheet());
            final MarkdownBuilder builder = MarkdownBuilder(
              delegate: _LongPressDelegate(context: ctx, recognizer: recognizer),
              selectable: false,
              styleSheet: styleSheet,
              imageDirectory: null,
              imageBuilder: null,
              checkboxBuilder: null,
              bulletBuilder: null,
              builders: <String, MarkdownElementBuilder>{},
              paddingBuilders: <String, MarkdownPaddingBuilder>{},
              listItemCrossAxisAlignment: MarkdownListItemCrossAxisAlignment.baseline,
            );
            built = builder.build(<md.Node>[
              md.Element('p', <md.Node>[
                md.Element(
                  'a',
                  <md.Node>[
                    md.Element.empty('img', <String, String>{'src': 'https://example.com/a.png'}),
                  ],
                  <String, String>{'href': 'https://example.com'},
                ),
              ]),
            ]);
            return const SizedBox.shrink();
          },
        ),
      );

      expect(built, isNotEmpty);
    });
  });
}

class _LongPressDelegate extends MarkdownBuilderDelegate {
  _LongPressDelegate({required this.context, required this.recognizer});

  @override
  final BuildContext context;

  final LongPressGestureRecognizer recognizer;

  @override
  GestureRecognizer createLink(String text, String? href, String title) => recognizer;

  @override
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code) => TextSpan(text: code);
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

// Renamed from _RecordingPaddingBuilder when merging master: #151 added a
// different _RecordingPaddingBuilder (a bare visit counter), so the two
// helpers could not keep the same name in one file.
class _EventRecordingPaddingBuilder extends MarkdownPaddingBuilder {
  _EventRecordingPaddingBuilder(this.events);

  final List<String> events;

  @override
  void visitElementBefore(md.Element element) {
    events.add('padding-before');
  }

  @override
  EdgeInsets getPadding() => const EdgeInsets.all(9);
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

class _SparseSheetDelegate implements MarkdownBuilderDelegate {
  _SparseSheetDelegate(this._context);

  final BuildContext _context;

  @override
  BuildContext get context => _context;

  @override
  GestureRecognizer createLink(String text, String? href, String title) => TapGestureRecognizer();

  @override
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code) => TextSpan(text: code, style: styleSheet.code);
}

/// A custom element builder that declares itself a block element and renders
/// a marker widget, so block-vs-inline treatment is observable in a test.
class _EmptyBlockBuilder extends MarkdownElementBuilder {
  @override
  bool isBlockElement() => true;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    return const Text('EM-BLOCK');
  }
}

/// Minimal delegate for direct [MarkdownBuilder.extractTextFromElement] tests:
/// that method only walks the AST, so none of the delegate hooks is invoked.
class _ExtractTextBuilderDelegate extends MarkdownBuilderDelegate {
  @override
  BuildContext get context => throw UnimplementedError('extractTextFromElement tests do not need a BuildContext');

  @override
  GestureRecognizer createLink(String text, String? href, String title) =>
      throw UnimplementedError('extractTextFromElement tests do not create links');

  @override
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code) =>
      throw UnimplementedError('extractTextFromElement tests do not format code');
}

MarkdownBuilder _newExtractTextBuilder() => MarkdownBuilder(
  delegate: _ExtractTextBuilderDelegate(),
  selectable: false,
  styleSheet: MarkdownStyleSheet(),
  imageDirectory: '',
  imageBuilder: null,
  checkboxBuilder: null,
  bulletBuilder: null,
  builders: const <String, MarkdownElementBuilder>{},
  paddingBuilders: const <String, MarkdownPaddingBuilder>{},
  listItemCrossAxisAlignment: MarkdownListItemCrossAxisAlignment.baseline,
);
// --- Issue #195 span-merge regressions --------------------------------------
//
// `_getInlineSpansFromSpan` used to merge with inverted precedence
// (`childSpan.style?.merge(span.style)` — parent winning, `null` child style
// dropping the parent entirely), dropped nested `children` past depth 1 and
// dropped `mouseCursor`; `_mergeSimilarTextSpans` omitted `mouseCursor` from
// its match and from the merged span. These tests drive the real pipeline
// (parse -> spans -> merge -> RichText) through a custom inline builder, so
// they fail on the unfixed code and pass on the fix.

/// An inline syntax emitting one `xcrafted` element for `@@crafted@@`, so a
/// test injects a controlled [InlineSpan] tree into the real build.
class _CraftedInlineSyntax extends md.InlineSyntax {
  _CraftedInlineSyntax() : super(r'@@crafted@@');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element('xcrafted', <md.Node>[]));
    return true;
  }
}

/// An inline element builder rendering a fixed [InlineSpan] via `Text.rich`,
/// which the builder feeds through `_mergeInlineChildren` ->
/// `_getInlineSpansFromSpan` -> `_mergeSimilarTextSpans`.
class _CraftedInlineBuilder extends MarkdownElementBuilder {
  _CraftedInlineBuilder(this.span);

  final InlineSpan span;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    return Text.rich(span);
  }
}

/// Every [TextSpan] carrying text, as `(text, color, mouseCursor)`, in document
/// order (parents with children included).
List<(String, Color?, MouseCursor?)> spansWithText(InlineSpan span) {
  final out = <(String, Color?, MouseCursor?)>[];
  void walk(InlineSpan current) {
    if (current is TextSpan) {
      if (current.text != null) out.add((current.text!, current.style?.color, current.mouseCursor));
      for (final child in current.children ?? <InlineSpan>[]) {
        walk(child);
      }
    }
  }

  walk(span);
  return out;
}

/// The childless [TextSpan] leaves of [span], as `(text, color, mouseCursor)`,
/// in document order.
List<(String, Color?, MouseCursor?)> leafSpans(InlineSpan span) {
  final out = <(String, Color?, MouseCursor?)>[];
  void walk(InlineSpan current) {
    if (current is TextSpan) {
      if (current.children == null || current.children!.isEmpty) {
        out.add((current.text ?? '', current.style?.color, current.mouseCursor));
      } else {
        for (final child in current.children!) {
          walk(child);
        }
      }
    }
  }

  walk(span);
  return out;
}

/// The first [TextSpan] with [text] in [span]'s tree, or null.
TextSpan? findSpanByText(InlineSpan span, String text) {
  if (span is TextSpan) {
    if (span.text == text) return span;
    for (final child in span.children ?? <InlineSpan>[]) {
      final found = findSpanByText(child, text);
      if (found != null) return found;
    }
  }
  return null;
}

/// The single [RichText] the crafted document renders; fails if not exactly one.
RichText onlyRichText(WidgetTester tester) {
  expect(find.byType(RichText), findsOneWidget);
  return tester.widget<RichText>(find.byType(RichText));
}

void defineSpanMerge195() {
  group('span merge regressions (#195)', () {
    Widget craftedBody(InlineSpan span) {
      return MarkdownBody(
        data: '@@crafted@@',
        extensionSet: md.ExtensionSet.none,
        inlineSyntaxes: <md.InlineSyntax>[_CraftedInlineSyntax()],
        builders: <String, MarkdownElementBuilder>{'xcrafted': _CraftedInlineBuilder(span)},
      );
    }

    testWidgets('a null child style inherits the parent and a child override wins', (tester) async {
      const red = Color(0xFFFF0000);
      const blue = Color(0xFF0000FF);
      final span = TextSpan(
        style: const TextStyle(color: red),
        children: <InlineSpan>[
          const TextSpan(text: 'a'),
          TextSpan(
            text: 'b',
            style: const TextStyle(color: blue),
          ),
        ],
      );
      await tester.pumpWidget(boilerplate(craftedBody(span)));
      final rich = onlyRichText(tester);
      // 'a' must be red (null child style inherits parent) and 'b' must be
      // blue (child override wins). The inverted merge made 'a' default and
      // 'b' red. mouseCursor is a framework default for null and is not
      // asserted here — the mouseCursor rules are covered below.
      expect(spansWithText(rich.text).map((s) => (s.$1, s.$2)), <(String, Color)>[('a', red), ('b', blue)]);
    });

    testWidgets('nested children past depth 1 keep their text and merged styles', (tester) async {
      const red = Color(0xFFFF0000);
      const blue = Color(0xFF0000FF);
      final span = TextSpan(
        style: const TextStyle(color: red),
        children: <InlineSpan>[
          TextSpan(
            text: 'a',
            children: <InlineSpan>[
              TextSpan(
                text: 'b',
                style: const TextStyle(color: blue),
              ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(boilerplate(craftedBody(span)));
      final rich = onlyRichText(tester);
      // The grandchild 'b' must survive (the old code dropped it) with blue,
      // nested under 'a', and 'a' must carry the red parent style.
      final a = findSpanByText(rich.text, 'a')!;
      final b = findSpanByText(rich.text, 'b')!;
      expect(a.style?.color, red);
      expect(b.style?.color, blue);
      expect(a.children, isNotNull);
      expect(a.children!.any((c) => c is TextSpan && c.text == 'b'), isTrue);
    });

    testWidgets('adjacent spans with different mouseCursor are not merged', (tester) async {
      final span = TextSpan(
        children: <InlineSpan>[
          const TextSpan(text: 'x', mouseCursor: SystemMouseCursors.precise),
          const TextSpan(text: 'y', mouseCursor: SystemMouseCursors.help),
        ],
      );
      await tester.pumpWidget(boilerplate(craftedBody(span)));
      final rich = onlyRichText(tester);
      // Different cursors must stay separate, each keeping its cursor; the old
      // merge dropped the cursors and collapsed them into one span.
      expect(leafSpans(rich.text), <(String, Color?, MouseCursor?)>[
        ('x', null, SystemMouseCursors.precise),
        ('y', null, SystemMouseCursors.help),
      ]);
    });

    testWidgets('adjacent spans with identical mouseCursor merge and preserve it', (tester) async {
      final span = TextSpan(
        children: <InlineSpan>[
          const TextSpan(text: 'm', mouseCursor: SystemMouseCursors.precise),
          const TextSpan(text: 'n', mouseCursor: SystemMouseCursors.precise),
        ],
      );
      await tester.pumpWidget(boilerplate(craftedBody(span)));
      final rich = onlyRichText(tester);
      // Identical cursors still merge, and the merged span keeps the cursor
      // (the old merge dropped it).
      expect(leafSpans(rich.text), <(String, Color?, MouseCursor?)>[('mn', null, SystemMouseCursors.precise)]);
    });
  });
}
// --- Issue #193: guard unchecked AST reads in MarkdownBuilder ---------------
// Regression tests: build raw AST nodes that the old code read unchecked and
// that threw (FormatException / TypeError / StateError) before the fix. Each
// input goes through the default engine (empty custom-builder maps), the same
// paths the string-based list/image/footnote tests cover.

/// Minimal [MarkdownBuilderDelegate] over a live [BuildContext]. The #193
/// inputs contain no links or code spans, so the callbacks are inert.
class _Issue193Delegate extends MarkdownBuilderDelegate {
  _Issue193Delegate(this._context);

  final BuildContext _context;

  @override
  BuildContext get context => _context;

  @override
  GestureRecognizer createLink(String text, String? href, String title) => TapGestureRecognizer();

  @override
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code) => TextSpan(text: code);
}

/// Builds [nodes] with production-default builder configuration (empty custom
/// builder maps, so the default engine paths are exercised) and returns the
/// produced widgets. Throws if the builder reads an AST field unchecked.
List<Widget> _buildIssue193Nodes(BuildContext context, List<md.Node> nodes) {
  final builder = MarkdownBuilder(
    delegate: _Issue193Delegate(context),
    selectable: false,
    styleSheet: kFallbackStyle(context, null),
    imageDirectory: null,
    imageBuilder: null,
    checkboxBuilder: null,
    bulletBuilder: null,
    builders: const {},
    paddingBuilders: const {},
    listItemCrossAxisAlignment: MarkdownListItemCrossAxisAlignment.baseline,
  );
  return builder.build(nodes);
}

void defineIssue193Guards() {
  group('MarkdownBuilder issue #193 unchecked-AST guards', () {
    testWidgets('ol with a non-integer start builds without throwing', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Center(child: SizedBox.shrink())));
      final context = tester.element(find.byType(Center));
      final ol = md.Element('ol', <md.Node>[md.Element.text('li', 'first'), md.Element.text('li', 'second')])
        ..attributes['start'] = 'abc';
      final widgets = _buildIssue193Nodes(context, <md.Node>[ol]);
      await tester.pumpWidget(boilerplate(Column(children: widgets)));
      await tester.pump();
      expect(find.text('first'), findsOneWidget);
    });

    testWidgets("Element.empty('li') builds without throwing", (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Center(child: SizedBox.shrink())));
      final context = tester.element(find.byType(Center));
      final ul = md.Element('ul', <md.Node>[md.Element.empty('li')]);
      final widgets = _buildIssue193Nodes(context, <md.Node>[ul]);
      await tester.pumpWidget(boilerplate(Column(children: widgets)));
      await tester.pump();
      expect(widgets, isNotEmpty);
    });

    testWidgets("Element.empty('img') builds without throwing", (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Center(child: SizedBox.shrink())));
      final context = tester.element(find.byType(Center));
      final widgets = _buildIssue193Nodes(context, <md.Node>[md.Element.empty('img')]);
      await tester.pumpWidget(boilerplate(Column(children: widgets)));
      await tester.pump();
      expect(widgets, isNotNull);
    });

    testWidgets('empty sup as the first inline builds without throwing', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(const Center(child: SizedBox.shrink())));
      final context = tester.element(find.byType(Center));
      final p = md.Element('p', <md.Node>[md.Element('sup', <md.Node>[])]);
      final widgets = _buildIssue193Nodes(context, <md.Node>[p]);
      await tester.pumpWidget(boilerplate(Column(children: widgets)));
      await tester.pump();
      expect(widgets, isNotNull);
    });
  });
}
