// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

void main() => defineTests();

/// Wraps [child] in a right-to-left [Directionality] (issue #27).
Widget rtlBoilerplate(Widget child) {
  return Directionality(textDirection: TextDirection.rtl, child: child);
}

/// The [RenderParagraph] whose plain text is [text].
RenderParagraph paragraphOfText(WidgetTester tester, String text) {
  for (final Element element in find.byType(RichText).evaluate()) {
    final RichText richText = element.widget as RichText;
    if (richText.text.toPlainText().trim() == text) {
      return element.renderObject! as RenderParagraph;
    }
  }
  fail('no RichText renders "$text"');
}

void defineTests() {
  group('RTL', () {
    testWidgets('a short block sits at the right (start) edge', (WidgetTester tester) async {
      await tester.pumpWidget(rtlBoilerplate(const MarkdownBody(data: '# عنوان\nمتن کوتاه')));

      for (final String text in <String>['عنوان', 'متن کوتاه']) {
        final RenderParagraph paragraph = paragraphOfText(tester, text);
        expect(paragraph.textDirection, TextDirection.rtl, reason: '$text inherits the ambient direction');
        expect(
          paragraph.localToGlobal(Offset.zero).dx + paragraph.size.width,
          moreOrLessEquals(tester.view.physicalSize.width / tester.view.devicePixelRatio),
          reason: '$text is flush with the start (right) edge',
        );
      }
    });

    testWidgets('unordered list bullets precede items on the right', (WidgetTester tester) async {
      await tester.pumpWidget(rtlBoilerplate(const MarkdownBody(data: '- آیتم اول\n- second item')));

      final double bulletX = tester.getCenter(find.text('•').first).dx;
      final double itemX = tester.getCenter(find.text('آیتم اول')).dx;
      expect(bulletX, greaterThan(itemX), reason: 'the bullet is at the start (right) side of the item');
    });

    testWidgets('ordered list ordinals precede items on the right', (WidgetTester tester) async {
      await tester.pumpWidget(rtlBoilerplate(const MarkdownBody(data: '1. آیتم اول\n2. second item')));

      final double ordinalX = tester.getCenter(find.text('1.')).dx;
      final double itemX = tester.getCenter(find.text('آیتم اول')).dx;
      expect(ordinalX, greaterThan(itemX), reason: 'the ordinal is at the start (right) side of the item');
    });

    testWidgets('task list checkboxes precede items on the right', (WidgetTester tester) async {
      await tester.pumpWidget(rtlBoilerplate(const MarkdownBody(data: '- [ ] کار\n- [x] done')));

      final double checkboxX = tester.getCenter(find.byIcon(Icons.check_box_outline_blank)).dx;
      final double itemX = tester.getCenter(find.text('کار')).dx;
      expect(checkboxX, greaterThan(itemX), reason: 'the checkbox is at the start (right) side of the item');
    });

    testWidgets('table body cells align to the start edge', (WidgetTester tester) async {
      await tester.pumpWidget(
        rtlBoilerplate(const MarkdownBody(data: '|ستون|column|\n| --- | --- |\n| مقدار | value |')),
      );

      final Iterable<DefaultTextStyle> cells = tester.widgetList<DefaultTextStyle>(
        find.descendant(of: find.byType(TableCell), matching: find.byType(DefaultTextStyle)),
      );
      // Two header cells, then two body cells.
      expect(cells.length, 4);
      expect(cells.elementAt(2).textAlign, TextAlign.start, reason: 'a body cell follows the ambient direction');
      expect(cells.elementAt(3).textAlign, TextAlign.start, reason: 'a body cell follows the ambient direction');

      final Iterable<Wrap> wraps = tester.widgetList<Wrap>(
        find.descendant(of: find.byType(TableCell), matching: find.byType(Wrap)),
      );
      expect(wraps.elementAt(2).alignment, WrapAlignment.start, reason: 'the cell content packs at the start edge');
      expect(wraps.elementAt(3).alignment, WrapAlignment.start, reason: 'the cell content packs at the start edge');
    });

    testWidgets('an explicit align attribute stays physical', (WidgetTester tester) async {
      await tester.pumpWidget(rtlBoilerplate(const MarkdownBody(data: '|a|b|\n|:--|--:|\n|1|2|')));

      final Iterable<DefaultTextStyle> cells = tester.widgetList<DefaultTextStyle>(
        find.descendant(of: find.byType(TableCell), matching: find.byType(DefaultTextStyle)),
      );
      expect(cells.elementAt(2).textAlign, TextAlign.left, reason: 'align="left" is a physical left');
      expect(cells.elementAt(3).textAlign, TextAlign.right, reason: 'align="right" is a physical right');

      final Iterable<Wrap> wraps = tester.widgetList<Wrap>(
        find.descendant(of: find.byType(TableCell), matching: find.byType(Wrap)),
      );
      expect(wraps.elementAt(2).alignment, WrapAlignment.end, reason: 'physical left is the end edge under RTL');
      expect(wraps.elementAt(3).alignment, WrapAlignment.start, reason: 'physical right is the start edge under RTL');
    });

    testWidgets('blockquotes and code blocks keep their text at the start edge', (WidgetTester tester) async {
      await tester.pumpWidget(rtlBoilerplate(const MarkdownBody(data: '> نقل قول\n\n```\ncode();\n```')));

      for (final String text in <String>['نقل قول', 'code();']) {
        final RenderParagraph paragraph = paragraphOfText(tester, text);
        expect(paragraph.textAlign, TextAlign.start, reason: '$text follows the ambient direction');
      }
    });

    testWidgets('inline styles inside an RTL paragraph keep their text', (WidgetTester tester) async {
      await tester.pumpWidget(rtlBoilerplate(const MarkdownBody(data: '**قوی** و *مورب* و `کد`')));

      final RichText richText = tester.widget<RichText>(find.byType(RichText).first);
      expect(richText.text.toPlainText(), 'قوی و مورب و کد');
      expect(richText.textAlign, TextAlign.start);
    });
  });
}
