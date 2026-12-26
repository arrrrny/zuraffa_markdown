import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
import 'package:zuraffa_ui/dynamic_ui.dart';

import 'utils.dart';

ZfaThemeTokens _tokens() => ZfaThemeTokens(
  colors: const <String, Color>{'text.primary': Color(0xFF111111)},
  typography: const <String, TextStyle>{'text.body': TextStyle(fontSize: 21)},
);

SlotUiNode _node(Map<String, Object?> params) =>
    SlotUiNode.fromTrusted(contractId: 'zuraffa.markdown', slotName: zfaMarkdownSlotName, slotParams: params);

void main() => defineTests();

void defineTests() {
  group('the markdown slot contract', () {
    test('the slot id is the wire contract "zuraffa.markdown"', () {
      expect(zfaMarkdownSlotName, 'zuraffa.markdown');
    });

    test('registerZfaMarkdownSlots registers the slot on the registry', () {
      final ZfaWidgetRegistry registry = ZfaWidgetRegistry();
      registerZfaMarkdownSlots(registry);
      expect(registry.registeredSlotNames, contains('zuraffa.markdown'));
    });
  });

  group('ZfaMarkdownSlot', () {
    testWidgets('renders the data param as markdown', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(ZfaMarkdownSlot(node: _node(<String, Object?>{'data': 'Hello **world**'}))));
      final MarkdownBody body = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
      expect(body.data, 'Hello **world**');
      expect(find.textContaining('Hello'), findsOneWidget);
    });

    testWidgets('a missing data param renders nothing', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(ZfaMarkdownSlot(node: _node(<String, Object?>{}))));
      expect(find.byType(MarkdownBody), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);
    });

    testWidgets('a mistyped data param renders nothing', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(ZfaMarkdownSlot(node: _node(<String, Object?>{'data': 42}))));
      expect(find.byType(MarkdownBody), findsNothing);
    });

    testWidgets('selectable defaults to false and follows the param', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(ZfaMarkdownSlot(node: _node(<String, Object?>{'data': 'text'}))));
      expect(tester.widget<MarkdownBody>(find.byType(MarkdownBody)).selectable, isFalse);

      await tester.pumpWidget(
        boilerplate(ZfaMarkdownSlot(node: _node(<String, Object?>{'data': 'text', 'selectable': true}))),
      );
      expect(tester.widget<MarkdownBody>(find.byType(MarkdownBody)).selectable, isTrue);
    });

    testWidgets('a mistyped selectable param keeps the default', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(ZfaMarkdownSlot(node: _node(<String, Object?>{'data': 'text', 'selectable': 'yes'}))),
      );
      expect(tester.widget<MarkdownBody>(find.byType(MarkdownBody)).selectable, isFalse);
    });

    testWidgets('applies the v8 token sheet when a ZfaThemeScope is in scope', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          ZfaThemeScope(
            tokens: _tokens(),
            child: ZfaMarkdownSlot(node: _node(<String, Object?>{'data': 'text'})),
          ),
        ),
      );
      final MarkdownBody body = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
      expect(body.styleSheet!.p!.fontSize, 21);
    });

    testWidgets('leaves the style sheet to the fallback outside a v8 theme', (WidgetTester tester) async {
      await tester.pumpWidget(boilerplate(ZfaMarkdownSlot(node: _node(<String, Object?>{'data': 'text'}))));
      expect(tester.widget<MarkdownBody>(find.byType(MarkdownBody)).styleSheet, isNull);
    });
  });
}
