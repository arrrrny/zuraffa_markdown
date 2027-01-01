// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:zuraffa_ui/dynamic_ui.dart';
import 'package:flutter/material.dart' as sdk;
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('Style Sheet', () {
    test('styles map mirrors the named text style fields', () {
      const TextStyle p = TextStyle(fontSize: 10);
      const TextStyle a = TextStyle(fontSize: 11);
      const TextStyle code = TextStyle(fontSize: 12);
      final MarkdownStyleSheet sheet = MarkdownStyleSheet(p: p, a: a, code: code);

      expect(sheet.styles['a'], same(sheet.a));
      expect(sheet.styles['p'], same(sheet.p));
      expect(sheet.styles['li'], same(sheet.p));
      expect(sheet.styles['code'], same(sheet.code));
    });

    testWidgets('equality - Cupertino', (WidgetTester tester) async {
      const CupertinoThemeData theme = CupertinoThemeData(brightness: Brightness.light);

      final MarkdownStyleSheet style1 = MarkdownStyleSheet.fromCupertinoTheme(theme);
      final MarkdownStyleSheet style2 = MarkdownStyleSheet.fromCupertinoTheme(theme);
      expect(style1, equals(style2));
      expect(style1.hashCode, equals(style2.hashCode));
    });

    testWidgets('default Cupertino blockquote is an indented left rule, not a filled box', (WidgetTester tester) async {
      final MarkdownStyleSheet style = MarkdownStyleSheet.fromCupertinoTheme(
        const CupertinoThemeData(brightness: Brightness.light),
      );

      final BoxDecoration decoration = style.blockquoteDecoration! as BoxDecoration;
      expect(decoration.color, isNull);
      expect(decoration.borderRadius, isNull);
      expect((decoration.border! as Border).left.width, greaterThan(0));
      expect(style.blockquotePadding!.left, greaterThan(0));
      expect(style.blockquotePadding!.right, 0);
    });

    testWidgets('equality - Material', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);

      final MarkdownStyleSheet style1 = MarkdownStyleSheet.fromTheme(theme);
      final MarkdownStyleSheet style2 = MarkdownStyleSheet.fromTheme(theme);
      expect(style1, equals(style2));
      expect(style1.hashCode, equals(style2.hashCode));
    });

    testWidgets('MarkdownStyleSheet.fromCupertinoTheme', (WidgetTester tester) async {
      const CupertinoThemeData cTheme = CupertinoThemeData(brightness: Brightness.dark);

      final MarkdownStyleSheet style = MarkdownStyleSheet.fromCupertinoTheme(cTheme);

      // a
      expect(style.a!.color, CupertinoColors.link.darkColor);
      expect(style.a!.fontSize, cTheme.textTheme.textStyle.fontSize);

      // p
      expect(style.p, cTheme.textTheme.textStyle);

      // code
      expect(style.code!.color, cTheme.textTheme.textStyle.color);
      expect(style.code!.fontSize, cTheme.textTheme.textStyle.fontSize! * 0.85);
      expect(style.code!.fontFamily, 'monospace');

      // H1
      expect(style.h1!.color, cTheme.textTheme.textStyle.color);
      expect(style.h1!.fontSize, cTheme.textTheme.textStyle.fontSize! + 10);
      expect(style.h1!.fontWeight, FontWeight.w500);

      // H2
      expect(style.h2!.color, cTheme.textTheme.textStyle.color);
      expect(style.h2!.fontSize, cTheme.textTheme.textStyle.fontSize! + 8);
      expect(style.h2!.fontWeight, FontWeight.w500);

      // H3
      expect(style.h3!.color, cTheme.textTheme.textStyle.color);
      expect(style.h3!.fontSize, cTheme.textTheme.textStyle.fontSize! + 6);
      expect(style.h3!.fontWeight, FontWeight.w500);

      // H4
      expect(style.h4!.color, cTheme.textTheme.textStyle.color);
      expect(style.h4!.fontSize, cTheme.textTheme.textStyle.fontSize! + 4);
      expect(style.h4!.fontWeight, FontWeight.w500);

      // H5
      expect(style.h5!.color, cTheme.textTheme.textStyle.color);
      expect(style.h5!.fontSize, cTheme.textTheme.textStyle.fontSize! + 2);
      expect(style.h5!.fontWeight, FontWeight.w500);

      // H6
      expect(style.h6!.color, cTheme.textTheme.textStyle.color);
      expect(style.h6!.fontSize, cTheme.textTheme.textStyle.fontSize);
      expect(style.h6!.fontWeight, FontWeight.w500);

      // em
      expect(style.em!.color, cTheme.textTheme.textStyle.color);
      expect(style.em!.fontSize, cTheme.textTheme.textStyle.fontSize);
      expect(style.em!.fontStyle, FontStyle.italic);

      // strong
      expect(style.strong!.color, cTheme.textTheme.textStyle.color);
      expect(style.strong!.fontSize, cTheme.textTheme.textStyle.fontSize);
      expect(style.strong!.fontWeight, FontWeight.bold);

      // del
      expect(style.del!.color, cTheme.textTheme.textStyle.color);
      expect(style.del!.fontSize, cTheme.textTheme.textStyle.fontSize);
      expect(style.del!.decoration, TextDecoration.lineThrough);

      // blockqoute
      expect(style.blockquote, cTheme.textTheme.textStyle);

      // img
      expect(style.img, cTheme.textTheme.textStyle);

      // checkbox
      expect(style.checkbox!.color, cTheme.primaryColor);
      expect(style.checkbox!.fontSize, cTheme.textTheme.textStyle.fontSize);

      // tableHead
      expect(style.tableHead!.color, cTheme.textTheme.textStyle.color);
      expect(style.tableHead!.fontSize, cTheme.textTheme.textStyle.fontSize);
      expect(style.tableHead!.fontWeight, FontWeight.w600);

      // tableBody
      expect(style.tableBody, cTheme.textTheme.textStyle);
    });

    testWidgets('MarkdownStyleSheet.fromTheme', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.dark().copyWith(
        textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 12.0)),
      );

      final MarkdownStyleSheet style = MarkdownStyleSheet.fromTheme(theme);

      // a
      expect(style.a!.color, Colors.blue);

      // p
      expect(style.p, theme.textTheme.bodyMedium);

      // code
      expect(style.code!.color, theme.textTheme.bodyMedium!.color);
      expect(style.code!.fontSize, theme.textTheme.bodyMedium!.fontSize! * 0.85);
      expect(style.code!.fontFamily, 'monospace');
      expect(style.code!.backgroundColor, theme.cardTheme.color);

      // H1
      expect(style.h1, theme.textTheme.headlineSmall);

      // H2
      expect(style.h2, theme.textTheme.titleLarge);

      // H3
      expect(style.h3, theme.textTheme.titleMedium);

      // H4
      expect(style.h4, theme.textTheme.bodyLarge);

      // H5
      expect(style.h5, theme.textTheme.bodyLarge);

      // H6
      expect(style.h6, theme.textTheme.bodyLarge);

      // em
      expect(style.em!.fontStyle, FontStyle.italic);
      expect(style.em!.color, theme.textTheme.bodyMedium!.color);

      // strong
      expect(style.strong!.fontWeight, FontWeight.bold);
      expect(style.strong!.color, theme.textTheme.bodyMedium!.color);

      // del
      expect(style.del!.decoration, TextDecoration.lineThrough);
      expect(style.del!.color, theme.textTheme.bodyMedium!.color);

      // blockqoute
      expect(style.blockquote, theme.textTheme.bodyMedium);

      // img
      expect(style.img, theme.textTheme.bodyMedium);

      // checkbox
      expect(style.checkbox!.color, theme.primaryColor);
      expect(style.checkbox!.fontSize, theme.textTheme.bodyMedium!.fontSize);

      // tableHead
      expect(style.tableHead!.fontWeight, FontWeight.w600);

      // tableBody
      expect(style.tableBody, theme.textTheme.bodyMedium);
    });

    testWidgets('code style falls back to platform monospace fonts', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);
      const CupertinoThemeData cTheme = CupertinoThemeData(brightness: Brightness.light);

      for (final MarkdownStyleSheet style in <MarkdownStyleSheet>[
        MarkdownStyleSheet.fromTheme(theme),
        MarkdownStyleSheet.fromCupertinoTheme(cTheme),
        MarkdownStyleSheet.largeFromTheme(theme),
      ]) {
        expect(style.code!.fontFamily, 'monospace');
        expect(
          style.code!.fontFamilyFallback,
          containsAll(<String>['Menlo', 'Consolas', 'DejaVu Sans Mono', 'Liberation Mono', 'Courier New']),
        );
      }
    });

    testWidgets('merge 2 style sheets', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);
      final MarkdownStyleSheet style1 = MarkdownStyleSheet.fromTheme(theme);
      final MarkdownStyleSheet style2 = MarkdownStyleSheet(
        p: const TextStyle(color: Colors.red),
        blockquote: const TextStyle(fontSize: 16),
      );

      final MarkdownStyleSheet merged = style1.merge(style2);
      expect(merged.p!.color, Colors.red);
      expect(merged.blockquote!.fontSize, 16);
      expect(merged.blockquote!.color, theme.textTheme.bodyMedium!.color);
    });

    test('merge is null-safe on a sparse receiver (p on both sides)', () {
      final MarkdownStyleSheet merged = MarkdownStyleSheet(
        p: const TextStyle(fontSize: 12),
      ).merge(MarkdownStyleSheet(p: const TextStyle(color: Colors.red)));

      expect(merged.p!.fontSize, 12);
      expect(merged.p!.color, Colors.red);
    });

    test('merge is null-safe on a fully sparse receiver', () {
      final MarkdownStyleSheet merged = MarkdownStyleSheet().merge(
        MarkdownStyleSheet(a: const TextStyle(color: Colors.blue)),
      );

      expect(merged.a?.color, Colors.blue);
    });

    testWidgets('strutStyle survives copyWith and merge', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);
      final MarkdownStyleSheet style = MarkdownStyleSheet.fromTheme(theme);
      const StrutStyle strut = StrutStyle(fontSize: 18, height: 1.4);

      expect(style.strutStyle, isNull);
      expect(style.copyWith(strutStyle: strut).strutStyle, strut);
      expect(style.merge(MarkdownStyleSheet(strutStyle: strut)).strutStyle, strut);
      // A sheet without a strut leaves the merged one untouched.
      expect(style.copyWith(strutStyle: strut).merge(style).strutStyle, strut);
    });

    testWidgets('strutStyle participates in equality', (WidgetTester tester) async {
      const StrutStyle strut = StrutStyle(fontSize: 18, height: 1.4);
      final MarkdownStyleSheet style = MarkdownStyleSheet(strutStyle: strut);

      expect(style, MarkdownStyleSheet(strutStyle: strut));
      expect(style, isNot(MarkdownStyleSheet(strutStyle: const StrutStyle(fontSize: 20))));
      expect(style.hashCode, MarkdownStyleSheet(strutStyle: strut).hashCode);
    });

    testWidgets('tableMaxColumnWidth survives copyWith and merge', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);
      final MarkdownStyleSheet style = MarkdownStyleSheet.fromTheme(theme);

      expect(style.tableMaxColumnWidth, isNull);
      expect(style.copyWith(tableMaxColumnWidth: 280).tableMaxColumnWidth, 280);
      expect(style.merge(MarkdownStyleSheet(tableMaxColumnWidth: 120)).tableMaxColumnWidth, 120);
    });

    testWidgets('tableMaxColumnWidth participates in equality', (WidgetTester tester) async {
      final MarkdownStyleSheet style = MarkdownStyleSheet(tableMaxColumnWidth: 100);

      expect(style, MarkdownStyleSheet(tableMaxColumnWidth: 100));
      expect(style, isNot(MarkdownStyleSheet(tableMaxColumnWidth: 200)));
      expect(style.copyWith(tableMaxColumnWidth: 280), isNot(style));
      expect(style.hashCode, MarkdownStyleSheet(tableMaxColumnWidth: 100).hashCode);
    });

    testWidgets('tableScrollbarThumbVisibility survives copyWith and merge', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);
      final MarkdownStyleSheet style = MarkdownStyleSheet.fromTheme(theme)
          .copyWith(tableScrollbarThumbVisibility: true);

      expect(style.tableScrollbarThumbVisibility, isTrue);
      // copyWith on an unrelated field must not wipe the flag.
      expect(style.copyWith(blockSpacing: 12).tableScrollbarThumbVisibility, isTrue);
      // merge with a sheet that does not set the flag must keep it.
      expect(style.merge(MarkdownStyleSheet(p: const TextStyle(fontSize: 16))).tableScrollbarThumbVisibility, isTrue);
    });

    testWidgets('tableScrollbarThumbVisibility participates in equality', (WidgetTester tester) async {
      final MarkdownStyleSheet style = MarkdownStyleSheet(tableScrollbarThumbVisibility: true);

      expect(style, MarkdownStyleSheet(tableScrollbarThumbVisibility: true));
      expect(style, isNot(MarkdownStyleSheet(tableScrollbarThumbVisibility: false)));
      expect(style.hashCode, MarkdownStyleSheet(tableScrollbarThumbVisibility: true).hashCode);
      expect(style.hashCode, isNot(MarkdownStyleSheet(tableScrollbarThumbVisibility: false).hashCode));
    });

    testWidgets('textScaler and equivalent textScaleFactor have equal hashCode', (WidgetTester tester) async {
      final MarkdownStyleSheet byScaler = MarkdownStyleSheet(textScaler: const TextScaler.linear(2.0));
      final MarkdownStyleSheet byFactor = MarkdownStyleSheet(textScaleFactor: 2.0);

      expect(byScaler, byFactor);
      expect(byScaler.hashCode, byFactor.hashCode);
    });

    testWidgets('listBulletTextAlign survives copyWith and merge', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);
      final MarkdownStyleSheet style = MarkdownStyleSheet.fromTheme(theme);

      expect(style.listBulletTextAlign, isNull);
      expect(style.copyWith(listBulletTextAlign: TextAlign.left).listBulletTextAlign, TextAlign.left);
      expect(
        style.merge(MarkdownStyleSheet(listBulletTextAlign: TextAlign.right)).listBulletTextAlign,
        TextAlign.right,
      );
    });

    testWidgets('listBulletTextAlign participates in equality', (WidgetTester tester) async {
      final MarkdownStyleSheet style = MarkdownStyleSheet(listBulletTextAlign: TextAlign.center);

      expect(style, MarkdownStyleSheet(listBulletTextAlign: TextAlign.center));
      expect(style, isNot(MarkdownStyleSheet(listBulletTextAlign: TextAlign.left)));
      expect(style.copyWith(listBulletTextAlign: TextAlign.right), isNot(style));
      expect(style.hashCode, MarkdownStyleSheet(listBulletTextAlign: TextAlign.center).hashCode);
    });

    testWidgets('tableMaxColumnWidth rejects a negative value', (WidgetTester tester) async {
      expect(() => MarkdownStyleSheet(tableMaxColumnWidth: -10), throwsAssertionError);
      expect(() => MarkdownStyleSheet().copyWith(tableMaxColumnWidth: -10), throwsAssertionError);
    });

    testWidgets('create based on which theme', (WidgetTester tester) async {
      const String data = '[title](url)';
      await tester.pumpWidget(
        boilerplate(const Markdown(data: data, styleSheetTheme: MarkdownStyleSheetBaseTheme.cupertino)),
      );

      final Text widget = tester.widget(find.byType(Text));
      expect(widget.textSpan!.style!.color, CupertinoColors.link.color);
    });

    testWidgets('apply 2 distinct style sheets', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);

      final MarkdownStyleSheet style1 = MarkdownStyleSheet.fromTheme(theme);
      final MarkdownStyleSheet style2 = MarkdownStyleSheet.largeFromTheme(theme);
      expect(style1, isNot(style2));

      await tester.pumpWidget(boilerplate(Markdown(data: '# Test', styleSheet: style1)));

      final RichText text1 = tester.widget(find.byType(RichText));
      await tester.pumpWidget(boilerplate(Markdown(data: '# Test', styleSheet: style2)));
      final RichText text2 = tester.widget(find.byType(RichText));

      expect(text1.text, isNot(text2.text));
    });

    testWidgets('use stylesheet option listBulletPadding', (WidgetTester tester) async {
      const double paddingX = 20.0;
      final MarkdownStyleSheet style = MarkdownStyleSheet(
        listBulletPadding: const EdgeInsets.symmetric(horizontal: paddingX),
      );

      await tester.pumpWidget(boilerplate(Markdown(data: '1. Bullet\n 2. Bullet\n * Bullet', styleSheet: style)));

      final List<Padding> paddings = tester.widgetList<Padding>(find.byType(Padding)).toList();

      expect(paddings.length, 3);
      expect(paddings.every((Padding p) => p.padding.along(Axis.horizontal) == paddingX * 2), true);
    });

    testWidgets('check widgets for use stylesheet option h1Padding', (WidgetTester tester) async {
      const String data = '# Header';
      const double paddingX = 20.0;
      final MarkdownStyleSheet style = MarkdownStyleSheet(h1Padding: const EdgeInsets.symmetric(horizontal: paddingX));

      await tester.pumpWidget(boilerplate(MarkdownBody(data: data, styleSheet: style)));

      final Iterable<Widget> widgets = selfAndDescendantWidgetsOf(find.byType(MarkdownBody), tester);
      expectWidgetTypes(widgets, <Type>[MarkdownBody, Column, Padding, Wrap, Text, RichText]);
      expectTextStrings(widgets, <String>['Header']);
    });

    testWidgets('use stylesheet option pPadding', (WidgetTester tester) async {
      const double paddingX = 20.0;
      final MarkdownStyleSheet style = MarkdownStyleSheet(pPadding: const EdgeInsets.symmetric(horizontal: paddingX));

      await tester.pumpWidget(
        boilerplate(Markdown(data: 'Test line 1\n\nTest line 2\n\nTest line 3\n# H1', styleSheet: style)),
      );

      final List<Padding> paddings = tester.widgetList<Padding>(find.byType(Padding)).toList();

      expect(paddings.length, 3);
      expect(paddings.every((Padding p) => p.padding.along(Axis.horizontal) == paddingX * 2), true);
    });

    testWidgets('use stylesheet option h1Padding-h6Padding', (WidgetTester tester) async {
      const double paddingX = 20.0;
      final MarkdownStyleSheet style = MarkdownStyleSheet(
        h1Padding: const EdgeInsets.symmetric(horizontal: paddingX),
        h2Padding: const EdgeInsets.symmetric(horizontal: paddingX),
        h3Padding: const EdgeInsets.symmetric(horizontal: paddingX),
        h4Padding: const EdgeInsets.symmetric(horizontal: paddingX),
        h5Padding: const EdgeInsets.symmetric(horizontal: paddingX),
        h6Padding: const EdgeInsets.symmetric(horizontal: paddingX),
      );

      await tester.pumpWidget(
        boilerplate(Markdown(data: 'Test\n\n# H1\n## H2\n### H3\n#### H4\n##### H5\n###### H6\n', styleSheet: style)),
      );

      final List<Padding> paddings = tester.widgetList<Padding>(find.byType(Padding)).toList();

      expect(paddings.length, 6);
      expect(paddings.every((Padding p) => p.padding.along(Axis.horizontal) == paddingX * 2), true);
    });

    testWidgets('deprecated textScaleFactor is converted to linear scaler', (WidgetTester tester) async {
      const double scaleFactor = 2.0;
      final MarkdownStyleSheet style = MarkdownStyleSheet(textScaleFactor: scaleFactor);

      expect(style.textScaler, const TextScaler.linear(scaleFactor));
      expect(style.textScaleFactor, scaleFactor);
    });

    testWidgets('deprecated textScaleFactor is null when a scaler is provided', (WidgetTester tester) async {
      const TextScaler scaler = TextScaler.linear(2.0);
      final MarkdownStyleSheet style = MarkdownStyleSheet(textScaler: scaler);

      expect(style.textScaler, scaler);
      expect(style.textScaleFactor, null);
    });

    testWidgets('copyWith textScaler overwrites both textScaler and textScaleFactor', (WidgetTester tester) async {
      final MarkdownStyleSheet original = MarkdownStyleSheet(textScaleFactor: 2.0);

      const TextScaler newScaler = TextScaler.linear(3.0);
      final MarkdownStyleSheet copy = original.copyWith(textScaler: newScaler);

      expect(copy.textScaler, newScaler);
      expect(copy.textScaleFactor, null);
    });

    testWidgets('copyWith textScaleFactor overwrites both textScaler and textScaleFactor', (WidgetTester tester) async {
      final MarkdownStyleSheet original = MarkdownStyleSheet(textScaleFactor: 2.0);

      const double newScaleFactor = 3.0;
      final MarkdownStyleSheet copy = original.copyWith(textScaleFactor: newScaleFactor);

      expect(copy.textScaler, const TextScaler.linear(newScaleFactor));
      expect(copy.textScaleFactor, newScaleFactor);
    });

    // The tests below pin the exact values the mutation sweep flips in this
    // file: a boundary, an assert's message, and the defaults each factory
    // hands to a sheet. A mutant that changes one of them is a behavior
    // change, not an equivalent rewrite, so each is asserted directly.
    group('mutation coverage', () {
      testWidgets('tableMaxColumnWidth accepts zero and keeps its assert message', (WidgetTester tester) async {
        expect(() => MarkdownStyleSheet(tableMaxColumnWidth: 0), returnsNormally);
        expect(
          () => MarkdownStyleSheet(tableMaxColumnWidth: -10),
          throwsA(
            isA<AssertionError>().having(
              (AssertionError error) => error.message.toString(),
              'message',
              contains('tableMaxColumnWidth must be non-negative.'),
            ),
          ),
        );
      });

      testWidgets('fromTheme asserts a bodyMedium carrying a font size', (WidgetTester tester) async {
        expect(
          () => MarkdownStyleSheet.fromTheme(ThemeData(textTheme: const TextTheme(bodyMedium: TextStyle()))),
          throwsAssertionError,
        );
      });

      testWidgets('largeFromTheme asserts a bodyMedium carrying a font size', (WidgetTester tester) async {
        expect(
          () => MarkdownStyleSheet.largeFromTheme(ThemeData(textTheme: const TextTheme(bodyMedium: TextStyle()))),
          throwsAssertionError,
        );
      });

      testWidgets('fromCupertinoTheme asserts a text style carrying a font size', (WidgetTester tester) async {
        expect(
          () => MarkdownStyleSheet.fromCupertinoTheme(
            const CupertinoThemeData(textTheme: CupertinoTextThemeData(textStyle: TextStyle())),
          ),
          throwsAssertionError,
        );
      });

      testWidgets('fromTheme pins the code block geometry', (WidgetTester tester) async {
        final MarkdownStyleSheet style = MarkdownStyleSheet.fromTheme(ThemeData.light().copyWith(textTheme: textTheme));

        final BoxDecoration codeblock = style.codeblockDecoration! as BoxDecoration;
        expect(codeblock.borderRadius, BorderRadius.circular(2.0));
        expect(codeblock.color, isNotNull);
      });

      testWidgets('fromTheme pins its spacing defaults', (WidgetTester tester) async {
        final MarkdownStyleSheet style = MarkdownStyleSheet.fromTheme(ThemeData.light().copyWith(textTheme: textTheme));

        expect(style.listIndent, 24.0);
        expect(style.tablePadding, const EdgeInsets.only(bottom: 4.0));
        expect(style.tableCellsPadding, const EdgeInsets.fromLTRB(16, 8, 16, 8));
        expect(style.blockquotePadding, const EdgeInsets.only(left: 12, top: 4, bottom: 4));
        expect(style.codeblockPadding, const EdgeInsets.all(8.0));
      });

      testWidgets('largeFromTheme pins its scaled body and large defaults', (WidgetTester tester) async {
        final ThemeData theme = ThemeData.light().copyWith(textTheme: textTheme);
        final MarkdownStyleSheet style = MarkdownStyleSheet.largeFromTheme(theme);

        expect(style.code!.fontSize, theme.textTheme.bodyMedium!.fontSize! * 0.85);
        expect(style.blockSpacing, 8.0);
        expect(style.listIndent, 24.0);
        expect(style.tablePadding, const EdgeInsets.only(bottom: 4.0));
        expect(style.tableCellsPadding, const EdgeInsets.fromLTRB(16, 8, 16, 8));
        expect(style.blockquotePadding, const EdgeInsets.only(left: 12, top: 4, bottom: 4));
        expect(style.codeblockPadding, const EdgeInsets.all(8.0));
        expect((style.codeblockDecoration! as BoxDecoration).borderRadius, BorderRadius.circular(2.0));
      });

      testWidgets('largeFromSdkTheme pins its scaled body and large defaults', (WidgetTester tester) async {
        final sdk.ThemeData theme = sdk.ThemeData.light().copyWith(
          textTheme: const sdk.TextTheme(bodyMedium: sdk.TextStyle(fontSize: 20)),
        );
        final MarkdownStyleSheet style = MarkdownStyleSheet.largeFromSdkTheme(theme);

        expect(style.code!.fontSize, 20 * 0.85);
        expect(style.blockSpacing, 8.0);
        expect(style.listIndent, 24.0);
        expect(style.tablePadding, const EdgeInsets.only(bottom: 4.0));
      });

      testWidgets('copyWith rejects a scaler and a scale factor together', (WidgetTester tester) async {
        final MarkdownStyleSheet sheet = MarkdownStyleSheet(textScaler: const TextScaler.linear(1));

        expect(() => sheet.copyWith(textScaler: const TextScaler.linear(2), textScaleFactor: 2), throwsAssertionError);
      });

      testWidgets('merge keeps the other scale factor and drops the scaler', (WidgetTester tester) async {
        final MarkdownStyleSheet base = MarkdownStyleSheet.fromTheme(ThemeData.light().copyWith(textTheme: textTheme));
        final MarkdownStyleSheet other = MarkdownStyleSheet(textScaleFactor: 2);

        // Passing both the scaler and the factor to copyWith would trip its
        // assert, so a normal merge is itself the assertion.
        final MarkdownStyleSheet merged = base.merge(other);

        expect(merged.textScaleFactor, 2);
        expect(merged.textScaler, const TextScaler.linear(2));
      });

      testWidgets('hashCode separates different sheets', (WidgetTester tester) async {
        final MarkdownStyleSheet first = MarkdownStyleSheet(p: const TextStyle(fontSize: 10));
        final MarkdownStyleSheet second = MarkdownStyleSheet(p: const TextStyle(fontSize: 11));

        expect(first.hashCode, isNot(second.hashCode));
      });

      testWidgets('blockSpacingByTag participates in equality by content', (WidgetTester tester) async {
        final MarkdownStyleSheet a = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'p': 1});
        final MarkdownStyleSheet same = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'p': 1});
        final MarkdownStyleSheet longer = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'p': 1, 'li': 2});
        final MarkdownStyleSheet different = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'p': 2});

        expect(a, same);
        expect(a.hashCode, same.hashCode);
        expect(a, isNot(longer));
        expect(a, isNot(different));
      });

      testWidgets('Cupertino sheet pins its defaults and its light colors', (WidgetTester tester) async {
        final MarkdownStyleSheet style = MarkdownStyleSheet.fromCupertinoTheme(
          const CupertinoThemeData(brightness: Brightness.light),
        );

        expect(style.listIndent, 24);
        expect(style.tableCellsPadding, const EdgeInsets.fromLTRB(16, 8, 16, 8));

        expect(style.a!.color, CupertinoColors.link.color);
        expect((style.tableCellsDecoration! as BoxDecoration).color, CupertinoColors.systemGrey6.color);
        expect(
          ((style.blockquoteDecoration! as BoxDecoration).border! as Border).left.color,
          CupertinoColors.systemGrey4.color,
        );
        expect((style.codeblockDecoration! as BoxDecoration).color, CupertinoColors.systemGrey6.color);
        expect(
          ((style.horizontalRuleDecoration! as BoxDecoration).border! as Border).top.color,
          CupertinoColors.systemGrey4.color,
        );
      });

      testWidgets('Cupertino sheet pins its dark colors', (WidgetTester tester) async {
        final MarkdownStyleSheet style = MarkdownStyleSheet.fromCupertinoTheme(
          const CupertinoThemeData(brightness: Brightness.dark),
        );

        expect(style.a!.color, CupertinoColors.link.darkColor);
        expect((style.tableCellsDecoration! as BoxDecoration).color, CupertinoColors.systemGrey6.darkColor);
        expect(
          ((style.blockquoteDecoration! as BoxDecoration).border! as Border).left.color,
          CupertinoColors.systemGrey4.darkColor,
        );
        expect((style.codeblockDecoration! as BoxDecoration).color, CupertinoColors.systemGrey6.darkColor);
        expect(
          ((style.horizontalRuleDecoration! as BoxDecoration).border! as Border).top.color,
          CupertinoColors.systemGrey4.darkColor,
        );
      });
    });
  });

  group('Style Sheet mutation regressions', () {
    test('tableMaxColumnWidth accepts zero and rejects a negative width', () {
      expect(MarkdownStyleSheet(tableMaxColumnWidth: 0).tableMaxColumnWidth, 0);
      expect(
        () => MarkdownStyleSheet(tableMaxColumnWidth: -1),
        throwsA(
          isA<AssertionError>().having(
            (AssertionError error) => error.message,
            'message',
            'tableMaxColumnWidth must be non-negative.',
          ),
        ),
      );
    });

    testWidgets('fromTheme asserts that bodyMedium carries a fontSize', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: const TextTheme(bodyMedium: TextStyle()));
      expect(() => MarkdownStyleSheet.fromTheme(theme), throwsA(isA<AssertionError>()));
    });

    testWidgets('fromTheme stamps the code block radius', (WidgetTester tester) async {
      final MarkdownStyleSheet sheet = MarkdownStyleSheet.fromTheme(ThemeData.light().copyWith(textTheme: textTheme));
      expect((sheet.codeblockDecoration! as BoxDecoration).borderRadius, BorderRadius.circular(2.0));
    });

    test('fromZfaTokens sizes code from a 14px fallback when the body has no fontSize', () {
      final MarkdownStyleSheet sheet = MarkdownStyleSheet.fromZfaTokens(
        ZfaThemeTokens(
          colors: const <String, Color>{},
          typography: const <String, TextStyle>{'text.body': TextStyle()},
          spacing: UiSpacing.fromTrusted(),
        ),
      );
      expect(sheet.p!.fontSize, isNull);
      expect(sheet.code!.fontSize, 14 * 0.85);
    });

    testWidgets('fromCupertinoTheme asserts that the text style carries a fontSize', (WidgetTester tester) async {
      const CupertinoThemeData theme = CupertinoThemeData(textTheme: CupertinoTextThemeData(textStyle: TextStyle()));
      expect(() => MarkdownStyleSheet.fromCupertinoTheme(theme), throwsA(isA<AssertionError>()));
    });

    testWidgets('fromCupertinoTheme maps the default metrics', (WidgetTester tester) async {
      final MarkdownStyleSheet sheet = MarkdownStyleSheet.fromCupertinoTheme(
        const CupertinoThemeData(brightness: Brightness.light),
      );
      expect(sheet.listIndent, 24);
      expect(sheet.tableCellsPadding, const EdgeInsets.fromLTRB(16, 8, 16, 8));
      expect(sheet.blockquotePadding, const EdgeInsets.only(left: 16));
      expect(sheet.codeblockPadding, const EdgeInsets.all(8));
    });

    testWidgets('fromCupertinoTheme resolves the dark greys', (WidgetTester tester) async {
      final MarkdownStyleSheet sheet = MarkdownStyleSheet.fromCupertinoTheme(
        const CupertinoThemeData(brightness: Brightness.dark),
      );
      expect((sheet.tableCellsDecoration! as BoxDecoration).color, CupertinoColors.systemGrey6.darkColor);
      expect((sheet.codeblockDecoration! as BoxDecoration).color, CupertinoColors.systemGrey6.darkColor);
      expect(
        ((sheet.blockquoteDecoration! as BoxDecoration).border! as Border).left.color,
        CupertinoColors.systemGrey4.darkColor,
      );
      expect(
        ((sheet.horizontalRuleDecoration! as BoxDecoration).border! as Border).top.color,
        CupertinoColors.systemGrey4.darkColor,
      );
    });

    testWidgets('fromCupertinoTheme resolves the light greys', (WidgetTester tester) async {
      final MarkdownStyleSheet sheet = MarkdownStyleSheet.fromCupertinoTheme(
        const CupertinoThemeData(brightness: Brightness.light),
      );
      expect((sheet.tableCellsDecoration! as BoxDecoration).color, CupertinoColors.systemGrey6.color);
      expect((sheet.codeblockDecoration! as BoxDecoration).color, CupertinoColors.systemGrey6.color);
      expect(
        ((sheet.blockquoteDecoration! as BoxDecoration).border! as Border).left.color,
        CupertinoColors.systemGrey4.color,
      );
      expect(
        ((sheet.horizontalRuleDecoration! as BoxDecoration).border! as Border).top.color,
        CupertinoColors.systemGrey4.color,
      );
    });

    testWidgets('largeFromTheme asserts that bodyMedium carries a fontSize', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(textTheme: const TextTheme(bodyMedium: TextStyle()));
      expect(() => MarkdownStyleSheet.largeFromTheme(theme), throwsA(isA<AssertionError>()));
    });

    testWidgets('largeFromTheme derives the code style and the default metrics', (WidgetTester tester) async {
      final ThemeData theme = ThemeData.light().copyWith(
        textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 20.0)),
      );
      final MarkdownStyleSheet sheet = MarkdownStyleSheet.largeFromTheme(theme);
      expect(sheet.code!.fontSize, 17.0);
      expect(sheet.blockSpacing, 8.0);
      expect(sheet.listIndent, 24.0);
      expect(sheet.tablePadding, const EdgeInsets.only(bottom: 4.0));
      expect(sheet.tableCellsPadding, const EdgeInsets.fromLTRB(16, 8, 16, 8));
      expect(sheet.blockquotePadding, const EdgeInsets.only(left: 12, top: 4, bottom: 4));
      expect(sheet.codeblockPadding, const EdgeInsets.all(8.0));
      expect((sheet.codeblockDecoration! as BoxDecoration).borderRadius, BorderRadius.circular(2.0));
      expect(((sheet.horizontalRuleDecoration! as BoxDecoration).border! as Border).top.width, 5.0);
    });

    test('hashCode distinguishes sheets that differ', () {
      final MarkdownStyleSheet first = MarkdownStyleSheet(listIndent: 1);
      final MarkdownStyleSheet second = MarkdownStyleSheet(listIndent: 2);
      expect(first, isNot(equals(second)));
      expect(first.hashCode, isNot(second.hashCode));
    });

    test('blockSpacingByTag takes part in equality and hashCode', () {
      final MarkdownStyleSheet first = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'p': 1});
      final MarkdownStyleSheet same = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'p': 1});
      final MarkdownStyleSheet other = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'p': 2});
      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(other));
      expect(first.hashCode, isNot(other.hashCode));
      final MarkdownStyleSheet keyOnly = MarkdownStyleSheet(blockSpacingByTag: <String, double>{'q': 1});
      expect(first, isNot(keyOnly));
      expect(first.hashCode, isNot(keyOnly.hashCode));
    });

    test('copyWith rejects a scaler and a scale factor together', () {
      expect(
        () => MarkdownStyleSheet().copyWith(textScaler: const TextScaler.linear(2), textScaleFactor: 2),
        throwsA(
          isA<AssertionError>().having(
            (AssertionError error) => error.message,
            'message',
            'copyWith cannot take both textScaler and textScaleFactor.',
          ),
        ),
      );
    });
  });
}
