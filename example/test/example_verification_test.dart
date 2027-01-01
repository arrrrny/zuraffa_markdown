// Self-verifying headless test covering REQ-01..REQ-08 from EXAMPLE_PLAN.md
// (all 28 primary symbols on zuraffa_markdown.dart) completely offline.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:zuraffa_ui/dynamic_ui.dart';

class _CustomMarkdownWidget extends MarkdownWidget {
  const _CustomMarkdownWidget({required super.data});

  @override
  Widget build(BuildContext context, List<Widget>? children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children ?? const <Widget>[],
    );
  }
}

class _FakeDelegate implements MarkdownBuilderDelegate {
  _FakeDelegate(this._context);
  final BuildContext _context;

  @override
  BuildContext get context => _context;

  @override
  GestureRecognizer createLink(String text, String? href, String title) =>
      TapGestureRecognizer();

  @override
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code) =>
      TextSpan(text: code, style: styleSheet.code);
}

class _HrElementBuilder extends MarkdownElementBuilder {
  bool visited = false;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    visited = true;
    return const SizedBox(key: Key('custom-hr'), height: 2);
  }
}

class _HrPaddingBuilder extends MarkdownPaddingBuilder {
  bool called = false;

  @override
  EdgeInsets getPadding() {
    called = true;
    return const EdgeInsets.symmetric(vertical: 8);
  }
}

class _PlainCustomHighlighter extends SyntaxHighlighter {
  bool called = false;

  @override
  TextSpan format(String source) {
    called = true;
    return TextSpan(text: source);
  }
}

Widget _wrapMaterial(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? ThemeData.light(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('REQ-01: Core widgets & material_ui rendering', (tester) async {
    await tester.pumpWidget(
      _wrapMaterial(
        SingleChildScrollView(
          child: Column(
            children: const <Widget>[
              Markdown(
                data: '# Title\n\nHello **world** :smiley:',
                noScroll: true,
                softLineBreak: true,
              ),
              MarkdownBody(data: '**"책 5권"**처럼', relaxedEmphasis: true),
              Directionality(
                textDirection: TextDirection.rtl,
                child: _CustomMarkdownWidget(
                  data: '- مرحبا\n\nLine<br />Break',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Title'), findsOneWidget);
    expect(find.textContaining('**'), findsNothing);
    // ignore: avoid_print
    print('[PASS] REQ-01: Core widgets & material_ui rendering');
  });

  testWidgets('REQ-02: Styling & base themes', (tester) async {
    for (final baseTheme in MarkdownStyleSheetBaseTheme.values) {
      for (final align in MarkdownListItemCrossAxisAlignment.values) {
        await tester.pumpWidget(
          _wrapMaterial(
            Builder(
              builder: (context) {
                final sheet = MarkdownStyleSheet.fromTheme(Theme.of(context))
                    .copyWith(p: const TextStyle(fontSize: 15));
                return MarkdownBody(
                  data: '> quote\n\n- item one\n  line two',
                  styleSheet: sheet,
                  styleSheetTheme: baseTheme,
                  listItemCrossAxisAlignment: align,
                );
              },
            ),
            theme: baseTheme == MarkdownStyleSheetBaseTheme.cupertino
                ? ThemeData.dark()
                : ThemeData.light(),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    }
    // ignore: avoid_print
    print('[PASS] REQ-02: Styling & base themes');
  });

  testWidgets('REQ-03: Builder engine & custom builders', (tester) async {
    final hrBuilder = _HrElementBuilder();
    final hrPadding = _HrPaddingBuilder();
    List<Widget>? builtWidgets;

    await tester.pumpWidget(
      _wrapMaterial(
        Builder(
          builder: (context) {
            final doc = md.Document(
              extensionSet: md.ExtensionSet.gitHubFlavored,
            );
            final nodes = doc.parseLines(const <String>['# Direct', '', '---']);
            final builder = MarkdownBuilder(
              delegate: _FakeDelegate(context),
              selectable: false,
              styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)),
              imageDirectory: null,
              imageBuilder: null,
              checkboxBuilder: null,
              bulletBuilder: null,
              builders: <String, MarkdownElementBuilder>{'hr': hrBuilder},
              paddingBuilders: <String, MarkdownPaddingBuilder>{
                'hr': hrPadding,
              },
              listItemCrossAxisAlignment:
                  MarkdownListItemCrossAxisAlignment.baseline,
              fitContent: true,
              softLineBreak: false,
            );
            builtWidgets = builder.build(nodes);
            return Column(children: builtWidgets!);
          },
        ),
      ),
    );
    expect(builtWidgets, isNotNull);
    expect(builtWidgets, isNotEmpty);
    expect(hrBuilder.visited, isTrue);
    expect(hrPadding.called, isTrue);
    expect(find.byKey(const Key('custom-hr')), findsOneWidget);
    // ignore: avoid_print
    print('[PASS] REQ-03: Builder engine & custom builders');
  });

  testWidgets('REQ-04: Task lists & bullet customization', (tester) async {
    final checkboxValues = <bool>[];
    final seenBulletStyles = <BulletStyle>{};
    final seenNestLevels = <int>{};

    Widget checkboxBuilder(bool value) {
      checkboxValues.add(value);
      return Text(value ? '[X]' : '[ ]');
    }

    Widget bulletBuilder(MarkdownBulletParameters params) {
      seenBulletStyles.add(params.style);
      seenNestLevels.add(params.nestLevel);
      return Text('${params.index}:');
    }

    final extensionSet = md.ExtensionSet(
      md.ExtensionSet.gitHubFlavored.blockSyntaxes,
      <md.InlineSyntax>[...md.ExtensionSet.gitHubFlavored.inlineSyntaxes],
    );

    await tester.pumpWidget(
      _wrapMaterial(
        MarkdownBody(
          data: '- [x] done\n- [ ] todo\n\n1. first\n   - nested',
          extensionSet: extensionSet,
          checkboxBuilder: checkboxBuilder,
          bulletBuilder: bulletBuilder,
        ),
      ),
    );
    expect(checkboxValues, containsAll(<bool>[true, false]));
    expect(
      seenBulletStyles,
      containsAll(<BulletStyle>[
        BulletStyle.orderedList,
        BulletStyle.unorderedList,
      ]),
    );
    expect(seenNestLevels, containsAll(<int>[0, 1]));
    // ignore: avoid_print
    print('[PASS] REQ-04: Task lists & bullet customization');
  });

  testWidgets('REQ-05: Syntax highlighting', (tester) async {
    final patternHighlighter = PatternSyntaxHighlighter(
      rules: <SyntaxHighlightRule>[
        SyntaxHighlightRule(
          pattern: RegExp(r'//.*'),
          style: const TextStyle(color: Color(0xFF888888)),
        ),
        SyntaxHighlightRule(
          pattern: RegExp(r'\b(final|return)\b'),
          style: const TextStyle(color: Color(0xFF0000FF)),
        ),
      ],
    );
    final span = patternHighlighter.format('final x = 1; // return');
    expect(span.toPlainText(), 'final x = 1; // return');
    final children = span.children!.cast<TextSpan>().toList();
    expect(children.map((c) => c.text), <String>[
      'final',
      ' x = 1; ',
      '// return',
    ]);
    expect(children[0].style?.color, const Color(0xFF0000FF));
    expect(children[1].style?.color, isNull);
    expect(children[2].style?.color, const Color(0xFF888888));

    final customHighlighter = _PlainCustomHighlighter();
    await tester.pumpWidget(
      _wrapMaterial(
        MarkdownBody(
          data: '`inline`\n\n```dart\nfinal a = 1;\n```\n\n```\n```',
          syntaxHighlighter: customHighlighter,
        ),
      ),
    );
    expect(customHighlighter.called, isTrue);
    expect(tester.takeException(), isNull);
    // ignore: avoid_print
    print('[PASS] REQ-05: Syntax highlighting');
  });

  testWidgets('REQ-06: Links, anchors & media builders', (tester) async {
    String? tappedHref;
    var imageBuilt = false;
    var videoBuilt = false;

    void onTap(String text, String? href, String title) {
      tappedHref = href;
    }

    Widget imgBuilder(Uri uri, String? title, String? alt) {
      imageBuilt = true;
      return const SizedBox(key: Key('fake-img'), width: 10, height: 10);
    }

    Widget vidBuilder(Uri uri, String? title, String? alt) {
      videoBuilt = true;
      return const SizedBox(key: Key('fake-vid'), width: 10, height: 10);
    }

    await tester.pumpWidget(
      _wrapMaterial(
        MarkdownBody(
          data:
              '[Query](app://reports?id=42&tab=summary)\n\n'
              '![alt](https://example.invalid/pic.png)\n\n'
              '[clip](https://example.invalid/demo.mp4)',
          onTapLink: onTap,
          anchorLinks: false,
          imageBuilder: imgBuilder,
          videoBuilder: vidBuilder,
        ),
      ),
    );
    expect(imageBuilt, isTrue);
    expect(videoBuilt, isTrue);
    await tester.tap(find.text('Query'));
    expect(tappedHref, 'app://reports?id=42&tab=summary');
    // ignore: avoid_print
    print('[PASS] REQ-06: Links, anchors & media builders');
  });

  testWidgets('REQ-07: Text selection & cross-block joining', (tester) async {
    await tester.pumpWidget(
      _wrapMaterial(
        MarkdownBody(
          data: 'First paragraph.\n\nSecond paragraph.',
          selectable: true,
          joinSelectedBlocks: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Select from the start of the first paragraph to the end of the second.
    final start = tester.getTopLeft(find.text('First paragraph.'));
    final end = tester.getBottomRight(find.text('Second paragraph.'));
    final gesture = await tester.startGesture(start);
    await tester.pump(
      const Duration(milliseconds: 600),
    ); // enter selection mode at start
    final total = end - start;
    final steps = (total.distance / 4).ceil().clamp(1, 400).toDouble();
    for (var i = 1; i <= steps; i++) {
      await gesture.moveBy(total / steps);
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();

    // Read the joined text (with block separators) from the real joiner
    // delegate that MarkdownBody wired up. onSelectionChanged reports each
    // block separately, so the joined multi-block text is read from the
    // delegate's getSelectedContent().
    String? joined;
    for (final container in tester.widgetList<SelectionContainer>(
      find.byType(SelectionContainer),
    )) {
      final delegate = container.delegate;
      if (delegate is NewlineJoiningSelectionDelegate) {
        final content = delegate.getSelectedContent();
        if (content != null && content.plainText.contains('\n')) {
          joined = content.plainText;
          break;
        }
      }
    }
    expect(joined, isNotNull);
    expect(joined, contains('First paragraph.'));
    expect(joined, contains('Second paragraph.'));
    expect(joined, contains('\n')); // joinSelectedBlocks separator
    // ignore: avoid_print
    print('[PASS] REQ-07: Text selection & cross-block joining');
  });

  testWidgets('REQ-08: Zuraffa v8 tokens & dynamic-UI slot integration', (
    tester,
  ) async {
    expect(zfaMarkdownSlotName, 'zuraffa.markdown');
    final registry = ZfaWidgetRegistry.defaultRegistry();
    registerZfaMarkdownSlots(registry);

    final validNode = SlotUiNode.fromTrusted(
      contractId: zfaMarkdownSlotName,
      slotName: zfaMarkdownSlotName,
      slotParams: const <String, Object?>{
        'data': '# Slot Heading',
        'selectable': true,
      },
    );
    final missingDataNode = SlotUiNode.fromTrusted(
      contractId: zfaMarkdownSlotName,
      slotName: zfaMarkdownSlotName,
      slotParams: const <String, Object?>{'data': 123},
    );

    ZfaThemeTokens? resolvedTokens;
    MarkdownStyleSheet? resolvedSheet;

    await tester.pumpWidget(
      _wrapMaterial(
        Column(
          children: <Widget>[
            Builder(
              builder: (context) {
                resolvedTokens = zfaThemeTokensOf(context);
                resolvedSheet = zfaMarkdownStyleSheetOf(context);
                return ZfaMarkdownSlot(node: validNode);
              },
            ),
            ZfaMarkdownSlot(node: missingDataNode),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Slot Heading'), findsOneWidget);
    // Outside a ZfaThemeScope both safely resolve to null.
    expect(resolvedTokens, isNull);
    expect(resolvedSheet, isNull);

    // ignore: avoid_print
    print('[PASS] REQ-08: Zuraffa v8 tokens & dynamic-UI slot integration');
    // ignore: avoid_print
    print('ALL CHECKS PASSED');
  });
}
