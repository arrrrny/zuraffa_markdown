import 'package:cupertino_ui/cupertino_ui.dart' as cupertino_ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:zuraffa_ui/dynamic_ui.dart';
import 'package:zuraffa_ui/zuraffa_ui.dart';

import 'utils.dart';

ZfaThemeTokens _tokens() => ZfaThemeTokens(
  colors: const <String, Color>{
    'accent.primary': Color(0xFF123456),
    'surface.muted': Color(0xFF654321),
    'border.default': Color(0xFFABCDEF),
  },
  typography: const <String, TextStyle>{
    'text.body': TextStyle(fontSize: 21),
    'text.headlineLarge': TextStyle(fontSize: 44),
    'text.title': TextStyle(fontSize: 33),
    'text.subtitle': TextStyle(fontSize: 27),
    'text.section': TextStyle(fontSize: 24),
    'text.blockquote': TextStyle(fontSize: 19),
    'text.table': TextStyle(fontSize: 15),
    'text.list': TextStyle(fontSize: 17),
  },
  spacing: UiSpacing.fromTrusted(xs: 2, sm: 6, md: 12, lg: 20, xl: 28, xxl: 40),
);

ZfaThemeTokens _bareTokens() => ZfaThemeTokens(
  colors: const <String, Color>{},
  typography: const <String, TextStyle>{},
  spacing: UiSpacing.fromTrusted(),
);

String? _leafStyle(WidgetTester tester) {
  final RichText rich = tester.widget<RichText>(find.byType(RichText).first);
  InlineSpan? leaf;
  void walk(InlineSpan span) {
    if (span is TextSpan) {
      if (span.children == null || span.children!.isEmpty) {
        leaf ??= span;
      }
      for (final InlineSpan child in span.children ?? const <InlineSpan>[]) {
        walk(child);
      }
    }
  }

  walk(rich.text);
  final TextStyle? style = (leaf as TextSpan?)?.style;
  return style == null ? null : 'size=${style.fontSize} color=${style.color}';
}

void main() => defineTests();

void defineTests() {
  group('MarkdownStyleSheet.fromZfaTokens', () {
    test('maps typography, colors and spacing from the token set', () {
      final MarkdownStyleSheet sheet = MarkdownStyleSheet.fromZfaTokens(_tokens());

      expect(sheet.p!.fontSize, 21);
      expect(sheet.h1!.fontSize, 44);
      expect(sheet.h2!.fontSize, 33);
      expect(sheet.h3!.fontSize, 27);
      expect(sheet.h4!.fontSize, 24);
      expect(sheet.h5!.fontSize, 24);
      expect(sheet.h6!.fontSize, 24);
      expect(sheet.blockquote!.fontSize, 19);
      expect(sheet.tableBody!.fontSize, 15);
      expect(sheet.tableHead!.fontSize, 15);
      expect(sheet.tableHead!.fontWeight, FontWeight.w600);
      expect(sheet.listBullet!.fontSize, 17);

      expect(sheet.a!.color, const Color(0xFF123456));
      expect(sheet.a!.decoration, TextDecoration.underline);
      expect(sheet.code!.backgroundColor, const Color(0xFF654321));
      expect(sheet.code!.fontSize, 21 * 0.85);
      expect(sheet.checkbox!.color, const Color(0xFF123456));
      expect(sheet.tableBorder!.top.color, const Color(0xFFABCDEF));
      expect(((sheet.blockquoteDecoration! as BoxDecoration).border! as Border).left.color, const Color(0xFF123456));
      expect((sheet.codeblockDecoration! as BoxDecoration).color, const Color(0xFF654321));
      expect(((sheet.horizontalRuleDecoration! as BoxDecoration).border! as Border).top.color, const Color(0xFFABCDEF));

      expect(sheet.blockSpacing, 6);
      expect(sheet.listIndent, 20);
      expect(sheet.listBulletPadding, const EdgeInsets.only(right: 2));
      expect(sheet.blockquotePadding, const EdgeInsets.fromLTRB(12, 2, 0, 2));
      expect(sheet.codeblockPadding, const EdgeInsets.all(6));
      expect(sheet.tableCellsPadding, const EdgeInsets.symmetric(horizontal: 12, vertical: 6));
    });

    test('falls back to the package defaults when a token is missing', () {
      final MarkdownStyleSheet sheet = MarkdownStyleSheet.fromZfaTokens(_bareTokens());

      expect(sheet.p, const TextStyle(fontSize: 14));
      expect(sheet.h1, const TextStyle(fontSize: 14));
      expect(sheet.code!.fontSize, 14 * 0.85);
      expect(sheet.blockSpacing, 8);
      expect(sheet.listIndent, 24);
      expect(sheet.listBulletPadding, const EdgeInsets.only(right: 4));
      expect(sheet.blockquotePadding, const EdgeInsets.fromLTRB(16, 4, 0, 4));
      expect(sheet.codeblockPadding, const EdgeInsets.all(8));
      expect(sheet.tableCellsPadding, const EdgeInsets.symmetric(horizontal: 16, vertical: 8));
    });

    test('defaults the code size when the body token carries no font size', () {
      final ZfaThemeTokens tokens = ZfaThemeTokens(
        colors: const <String, Color>{},
        typography: const <String, TextStyle>{'text.body': TextStyle(color: Color(0xFF000000))},
        spacing: UiSpacing.fromTrusted(),
      );

      final MarkdownStyleSheet sheet = MarkdownStyleSheet.fromZfaTokens(tokens);

      expect(sheet.p!.fontSize, isNull);
      expect(sheet.code!.fontSize, 14 * 0.85);
    });
  });

  group('zfaThemeTokensOf', () {
    testWidgets('reads the ambient ZfaThemeScope', (WidgetTester tester) async {
      final ZfaThemeTokens tokens = _tokens();
      late ZfaThemeTokens? resolved;
      await tester.pumpWidget(
        ZfaThemeScope(
          tokens: tokens,
          child: Builder(
            builder: (BuildContext context) {
              resolved = zfaThemeTokensOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(resolved, same(tokens));
    });

    testWidgets('derives tokens from the ambient ZfaTheme when no scope is mounted', (WidgetTester tester) async {
      final ZfaThemeData theme = ZfaThemeData(brightness: Brightness.dark);
      late ZfaThemeTokens? resolved;
      await tester.pumpWidget(
        ZfaTheme(
          data: theme,
          child: Builder(
            builder: (BuildContext context) {
              resolved = zfaThemeTokensOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(resolved, ZfaThemeTokens.fromThemeData(theme));
    });

    testWidgets('returns null outside a v8 theme', (WidgetTester tester) async {
      late ZfaThemeTokens? resolved;
      await tester.pumpWidget(
        Builder(
          builder: (BuildContext context) {
            resolved = zfaThemeTokensOf(context);
            return const SizedBox();
          },
        ),
      );
      expect(resolved, isNull);
    });
  });

  group('zfaMarkdownStyleSheetOf', () {
    testWidgets('resolves the sheet under a ZfaThemeScope', (WidgetTester tester) async {
      late MarkdownStyleSheet? resolved;
      await tester.pumpWidget(
        ZfaThemeScope(
          tokens: _tokens(),
          child: Builder(
            builder: (BuildContext context) {
              resolved = zfaMarkdownStyleSheetOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(resolved!.p!.fontSize, 21);
    });

    testWidgets('is null outside a v8 theme', (WidgetTester tester) async {
      late MarkdownStyleSheet? resolved;
      await tester.pumpWidget(
        Builder(
          builder: (BuildContext context) {
            resolved = zfaMarkdownStyleSheetOf(context);
            return const SizedBox();
          },
        ),
      );
      expect(resolved, isNull);
    });
  });

  group('the v8 fallback', () {
    testWidgets('MarkdownBody under a ZfaThemeScope renders the token text style', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          ZfaThemeScope(
            tokens: _tokens(),
            child: const MarkdownBody(data: 'plain text'),
          ),
        ),
      );
      expect(_leafStyle(tester), contains('size=21.0'));
    });

    testWidgets('wins over an explicit Cupertino base theme', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          cupertino_ui.CupertinoTheme(
            data: const cupertino_ui.CupertinoThemeData(),
            child: ZfaThemeScope(
              tokens: _tokens(),
              child: const MarkdownBody(data: 'plain text', styleSheetTheme: MarkdownStyleSheetBaseTheme.cupertino),
            ),
          ),
        ),
      );
      expect(_leafStyle(tester), contains('size=21.0'));
    });
  });
}
