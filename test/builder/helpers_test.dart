// Paired TDD test for the builder/helpers.dart part (split from builder.dart,
// commit 762f2c7). Pure refactor: behaviour is covered here and through the
// facade in test/builder_test.dart.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../utils.dart';

Widget _videoBuilder(Uri uri, String? title, String? alt) => Text('video:$uri');

void main() => defineTests();

void defineTests() {
  group('builder/helpers', () {
    testWidgets('a video link uses the video builder (_isVideoUri)', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(const Markdown(data: '[clip](https://example.com/a.mp4)', videoBuilder: _videoBuilder)),
      );
      expect(find.text('video:https://example.com/a.mp4'), findsOneWidget);
    });

    testWidgets('a wide table still renders (_tableNeedsHorizontalScroll path)', (WidgetTester tester) async {
      await tester.pumpWidget(
        boilerplate(
          const MarkdownBody(
            data: '|col1|col2|col3|col4|col5|col6|\n|---|---|---|---|---|---|\n|row1|row2|row3|row4|row5|row6|',
          ),
        ),
      );
      expect(find.text('col6'), findsOneWidget);
      expect(find.text('row6'), findsOneWidget);
    });
  });
}
