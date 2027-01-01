// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:zuraffa_markdown/src/anchor.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import 'utils.dart';

void main() => defineTests();

void defineTests() {
  group('markdownAnchorId', () {
    test('drops HTML tags of any length and an HTML comment', () {
      expect(markdownAnchorId('<strong>Hello</strong>'), 'hello');
      expect(markdownAnchorId('<!-- note -->Hello'), 'hello');
    });

    test('drops <, =, *, / and + as punctuation', () {
      expect(markdownAnchorId('a < b = c * d / e + f'), 'a--b--c--d--e--f');
    });

    test('drops general and supplemental punctuation block characters', () {
      expect(markdownAnchorId('a\u2013b\u2E10c'), 'abc');
    });
  });

  group('Anchors', () {
    testWidgets('a fragment link scrolls its heading into view in a lazy list', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      final String filler = List<String>.filled(60, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            data: '[Go to the target](#target-heading)\n\n$filler\n\n## Target heading',
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      // The heading sits far below the viewport and is not built yet.
      expect(find.textContaining('Target heading', skipOffstage: false), findsNothing);

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(find.textContaining('Target heading'), findsOneWidget);
      // Built is not enough: the heading must be inside the viewport.
      final Rect listRect = tester.getRect(find.byType(ListView));
      final Rect headingRect = tester.getRect(find.textContaining('Target heading'));
      expect(headingRect.top, greaterThanOrEqualTo(listRect.top - 0.5));
      expect(headingRect.bottom, lessThanOrEqualTo(listRect.bottom + 0.5));
      expect(tapped, isEmpty);
    });

    testWidgets('a fragment link reveals a heading nested in a blockquote', (WidgetTester tester) async {
      final String filler = List<String>.filled(60, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(boilerplate(Markdown(data: '[Go](#nested)\n\n$filler\n\n> ## Nested')));

      expect(find.textContaining('Nested', skipOffstage: false), findsNothing);

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(find.textContaining('Nested'), findsOneWidget);
      final Rect listRect = tester.getRect(find.byType(ListView));
      final Rect headingRect = tester.getRect(find.textContaining('Nested'));
      expect(headingRect.top, greaterThanOrEqualTo(listRect.top - 0.5));
      expect(headingRect.bottom, lessThanOrEqualTo(listRect.bottom + 0.5));
    });

    testWidgets('a fragment link reveals a heading above the viewport', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(60, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(
        boilerplate(Markdown(controller: controller, data: '## Target\n\n$filler\n\n[Go](#target)')),
      );

      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.textContaining('Target', skipOffstage: false), findsNothing);

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(find.textContaining('Target'), findsOneWidget);
    });

    testWidgets('heading anchors use GitHub-style ids', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data:
                '[punctuation](#hello-world) [formatting](#bold-heading) [encoded](#Hello%20World)'
                '\n\n## Hello, World!'
                '\n\n## **Bold** Heading',
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      for (final TapGestureRecognizer recognizer in _linkRecognizers(tester)) {
        recognizer.onTap!();
      }
      await tester.pumpAndSettle();

      expect(tapped, isEmpty);
    });

    testWidgets('repeated headings are suffixed and the suffix resolves', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data:
                '[first](#repeat) [second](#repeat-1) [missing](#repeat-2)'
                '\n\n## Repeat'
                '\n\n## Repeat',
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      for (final TapGestureRecognizer recognizer in _linkRecognizers(tester)) {
        recognizer.onTap!();
      }
      await tester.pumpAndSettle();

      expect(tapped, <String?>['#repeat-2']);
    });

    testWidgets('an unmatched fragment still reaches onTapLink', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[missing](#nowhere)\n\n## Present',
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(tapped, <String?>['#nowhere']);
    });

    testWidgets('anchorLinks: false keeps delivering fragments to onTapLink', (WidgetTester tester) async {
      final List<String?> tapped = <String?>[];
      await tester.pumpWidget(
        boilerplate(
          MarkdownBody(
            data: '[go](#present)\n\n## Present',
            anchorLinks: false,
            onTapLink: (String text, String? href, String title) => tapped.add(href),
          ),
        ),
      );

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(tapped, <String?>['#present']);
    });

    testWidgets('an anchor link is tappable without onTapLink', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(40, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(
        boilerplate(
          SingleChildScrollView(
            controller: controller,
            child: MarkdownBody(data: '[x](#target)\n\n$filler\n\n## Target'),
          ),
        ),
      );

      expect(controller.offset, 0);
      // An anchor-only link keeps the text's natural layout (no 48px target is
      // reserved), so the tap lands on the glyph itself.
      final Rect textRect = tester.getRect(find.byType(RichText).first);
      await tester.tapAt(textRect.center);
      await tester.pumpAndSettle();

      expect(controller.offset, greaterThan(0));
    });

    testWidgets('a fragment in MarkdownBody scrolls an ancestor scroll view', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(40, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(
        boilerplate(
          SingleChildScrollView(
            controller: controller,
            child: MarkdownBody(data: '[go](#target)\n\n$filler\n\n## Target'),
          ),
        ),
      );

      expect(controller.offset, 0);
      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      expect(controller.offset, greaterThan(0));
    });

    testWidgets('the anchor search lands on a uniform list target in its first probe', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String before = List<String>.filled(34, 'alpha').join('\n\n');
      final String between = List<String>.filled(26, 'beta').join('\n\n');
      final String after = List<String>.filled(40, 'gamma').join('\n\n');
      final String data = '$before\n\n[go](#target)\n\n$between\n\n## Target\n\n$after';

      Widget build(MarkdownStyleSheet sheet) => boilerplate(
        SizedBox(
          height: 300,
          child: Markdown(controller: controller, padding: EdgeInsets.zero, styleSheet: sheet, data: data),
        ),
      );

      await tester.pumpWidget(build(MarkdownStyleSheet(blockSpacing: 0)));
      final double blockHeight = tester.getSize(find.byType(RichText).first).height;
      expect(blockHeight, greaterThan(1));
      await tester.pumpWidget(build(MarkdownStyleSheet(blockSpacing: blockHeight)));
      await tester.pumpAndSettle();

      // The link block is block 34 (children index 2*34); scroll it into view
      // so its recognizer exists and the built range is non-trivial.
      controller.jumpTo(2 * 34 * blockHeight);
      await tester.pumpAndSettle();

      final List<double> jumps = <double>[];
      controller.addListener(() => jumps.add(controller.position.pixels));

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      // The heading is block 61, children index 122, offset 122 * blockHeight.
      expect(jumps, isNotEmpty);
      expect(jumps.first, closeTo(122 * blockHeight, 1.0));
    });

    testWidgets('the anchor search probes the midpoint when the estimate is out of range', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(30, 'word').join('\n\n');
      final String data = '[go](#target)\n\n$filler\n\n## Target';
      await tester.pumpWidget(
        boilerplate(
          SizedBox(
            height: 400,
            child: Markdown(controller: controller, padding: EdgeInsets.zero, data: data),
          ),
        ),
      );

      final List<double> jumps = <double>[];
      controller.addListener(() => jumps.add(controller.position.pixels));

      _linkRecognizers(tester).single.onTap!();
      final double midpoint = (controller.position.minScrollExtent + controller.position.maxScrollExtent) / 2;
      await tester.pumpAndSettle();

      expect(jumps, isNotEmpty);
      expect(jumps.first, closeTo(midpoint, 1.0));
    });

    testWidgets('a newer anchor tap supersedes an in-flight reveal', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(34, 'alpha').join('\n\n');
      final String after = List<String>.filled(40, 'gamma').join('\n\n');
      final String data = '[to a](#a) [to b](#b)\n\n## B\n\n$filler\n\n## A\n\n$after';

      Widget build(MarkdownStyleSheet sheet) => boilerplate(
        SizedBox(
          height: 300,
          child: Markdown(controller: controller, styleSheet: sheet, data: data),
        ),
      );

      await tester.pumpWidget(build(MarkdownStyleSheet(blockSpacing: 0)));
      final double blockHeight = tester.getSize(find.byType(RichText).first).height;
      await tester.pumpWidget(build(MarkdownStyleSheet(blockSpacing: blockHeight)));
      await tester.pumpAndSettle();

      final List<TapGestureRecognizer> links = _linkRecognizers(tester);
      expect(links, hasLength(2));
      final List<double> offsets = <double>[];
      controller.addListener(() => offsets.add(controller.position.pixels));

      links[0].onTap!();
      links[1].onTap!();
      await tester.pumpAndSettle();

      // The newer tap wins: the viewport ends at the near heading B.
      expect(controller.offset, lessThan(200));
      // The superseded search must not jump back to its original offset.
      expect(offsets.where((double offset) => offset < 1), isEmpty);
    });

    testWidgets('a superseded anchor search does not keep probing', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(50, 'word').join('\n\n');
      final String data = '[to a](#a) [to b](#b)\n\n## B\n\n@@tall@@\n\n@@tall@@\n\n$filler\n\n## A';
      await tester.pumpWidget(
        boilerplate(
          SizedBox(
            height: 400,
            child: Markdown(
              controller: controller,
              padding: EdgeInsets.zero,
              blockSyntaxes: <md.BlockSyntax>[_TallBlockSyntax()],
              builders: <String, MarkdownElementBuilder>{'xtall': _TallBuilder()},
              data: data,
            ),
          ),
        ),
      );

      final List<TapGestureRecognizer> links = _linkRecognizers(tester);
      expect(links, hasLength(2));
      final List<double> offsets = <double>[];
      controller.addListener(() => offsets.add(controller.position.pixels));

      links[0].onTap!();
      links[1].onTap!();
      await tester.pumpAndSettle();

      // The newer tap owns the final position; the superseded reveal stopped
      // after its first probe instead of jumping across the list.
      expect(controller.offset, lessThan(200));
      expect(offsets.where((double offset) => offset < 1), isEmpty);
    });

    testWidgets('a keyless anchor search restores the original offset when it cannot reveal', (
      WidgetTester tester,
    ) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(80, 'filler paragraph').join('\n\n');
      await tester.pumpWidget(
        boilerplate(
          SizedBox(
            height: 300,
            child: Markdown(
              controller: controller,
              padding: EdgeInsets.zero,
              builders: <String, MarkdownElementBuilder>{'h2': _SwallowedHeadingBuilder()},
              data: '[go](#target)\n\n## Target\n\n$filler',
            ),
          ),
        ),
      );
      final TapGestureRecognizer link = _linkRecognizers(tester).single;

      controller.jumpTo(400);
      await tester.pumpAndSettle();
      final List<double> jumps = <double>[];
      controller.addListener(() => jumps.add(controller.position.pixels));

      link.onTap!();
      await tester.pumpAndSettle();

      expect(jumps, isNotEmpty);
      expect(controller.offset, closeTo(400, 0.5));
    });

    testWidgets('a keyless heading anchor still searches the enclosing scroll view', (WidgetTester tester) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final String filler = List<String>.filled(20, 'filler paragraph').join('\n\n');
      await tester.pumpWidget(
        boilerplate(
          SizedBox(
            height: 200,
            child: SingleChildScrollView(
              controller: controller,
              child: MarkdownBody(
                data: '[go](#target)\n\n## Target\n\n$filler',
                builders: <String, MarkdownElementBuilder>{'h2': _SwallowedHeadingBuilder()},
              ),
            ),
          ),
        ),
      );

      final List<double> jumps = <double>[];
      controller.addListener(() => jumps.add(controller.position.pixels));
      _linkRecognizers(tester).single.onTap!();
      await tester.pump();
      await tester.pumpAndSettle();

      // The custom heading widget swallowed the keyed column, so the search
      // cannot reveal it; it must still probe the scrollable it lives in and
      // then restore the original offset.
      expect(jumps, isNotEmpty);
      expect(controller.offset, 0);
    });

    testWidgets('a heading whose block mounts a frame late is not rolled back', (WidgetTester tester) async {
      final String filler = List<String>.filled(60, 'Lorem ipsum dolor sit amet.').join('\n\n');
      await tester.pumpWidget(
        boilerplate(
          Markdown(
            builders: <String, MarkdownElementBuilder>{'blockquote': _DelayedBlockquoteBuilder()},
            data: '[Go to the target](#target-heading)\n\n$filler\n\n> ## Target heading\n\n$filler',
          ),
        ),
      );

      // The target sits far below the viewport inside a blockquote and is not
      // built until the reveal jumps toward it.
      expect(find.textContaining('Target heading', skipOffstage: false), findsNothing);

      _linkRecognizers(tester).single.onTap!();
      await tester.pumpAndSettle();

      // The heading's block mounts one frame late (its key attaches on the
      // follow-up frame). The built-index branch must wait for that frame and
      // not roll the offset back to the original, so the heading ends up
      // scrolled into view.
      expect(find.textContaining('Target heading'), findsOneWidget);
      final Rect listRect = tester.getRect(find.byType(ListView));
      final Rect headingRect = tester.getRect(find.textContaining('Target heading'));
      expect(headingRect.top, greaterThanOrEqualTo(listRect.top - 0.5));
      expect(headingRect.bottom, lessThanOrEqualTo(listRect.bottom + 0.5));
    });
  });
}

class _TallBlockSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^@@tall@@$');

  @override
  md.Node? parse(md.BlockParser parser) {
    parser.advance();
    return md.Element('xtall', <md.Node>[]);
  }
}

class _TallBuilder extends MarkdownElementBuilder {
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
    return const SizedBox(height: 2000);
  }
}

class _SwallowedHeadingBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitText(md.Text text, TextStyle? preferredStyle) => Text(text.text, style: preferredStyle);

  @override
  Widget? visitElementAfterWithContextAndChild(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
    Widget? child,
  ) {
    return const SizedBox(height: 40);
  }
}

/// Wraps [child] and mounts it one layout pass after the block is built, so a
/// heading inside delays its key attach by one frame while staying anchored.
class _DelayedFrame extends StatefulWidget {
  const _DelayedFrame({required this.child});

  final Widget child;

  @override
  State<_DelayedFrame> createState() => _DelayedFrameState();
}

class _DelayedFrameState extends State<_DelayedFrame> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) => _shown ? widget.child : const SizedBox.shrink();
}

class _DelayedBlockquoteBuilder extends MarkdownElementBuilder {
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
    if (child == null) {
      return null;
    }
    return _DelayedFrame(child: child);
  }
}

/// Every tap recognizer attached to a rendered link span, in document order.
List<TapGestureRecognizer> _linkRecognizers(WidgetTester tester) {
  final List<TapGestureRecognizer> recognizers = <TapGestureRecognizer>[];
  for (final Text text in tester.widgetList<Text>(find.byType(Text, skipOffstage: false))) {
    text.textSpan?.visitChildren((InlineSpan span) {
      if (span is TextSpan && span.recognizer is TapGestureRecognizer) {
        recognizers.add(span.recognizer! as TapGestureRecognizer);
      }
      return true;
    });
  }
  return recognizers;
}
