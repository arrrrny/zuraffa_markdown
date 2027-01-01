// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

void main() => defineTests();

void defineTests() {
  group('NewlineJoiningSelectionDelegate geometry', () {
    // Registers [selectables] on a fresh delegate, pumps the frame their
    // post-frame registration update runs in, and returns the delegate.
    Future<NewlineJoiningSelectionDelegate> joined(WidgetTester tester, List<_FakeSelectable> selectables) async {
      final NewlineJoiningSelectionDelegate delegate = NewlineJoiningSelectionDelegate();
      addTearDown(delegate.dispose);
      for (final _FakeSelectable selectable in selectables) {
        addTearDown(selectable.dispose);
        delegate.add(selectable);
      }
      // add() schedules the selectables' registration for the next frame.
      await tester.pumpWidget(const SizedBox());
      return delegate;
    }

    testWidgets('a block overlapping the previous one by the same-line tolerance still stacks', (
      WidgetTester tester,
    ) async {
      final NewlineJoiningSelectionDelegate delegate = await joined(tester, <_FakeSelectable>[
        _FakeSelectable('a', const <Rect>[Rect.fromLTWH(0, 0, 10, 20)]),
        // top 17 == previous.bottom 20 - tolerance 3: the boundary of the
        // same-line test, which is inclusive.
        _FakeSelectable('b', const <Rect>[Rect.fromLTWH(0, 17, 10, 20)]),
      ]);

      expect(delegate.getSelectedContent()!.plainText, 'a\nb');
    });

    testWidgets('a small vertical gap joins with one newline, not a blank line', (WidgetTester tester) async {
      final NewlineJoiningSelectionDelegate delegate = await joined(tester, <_FakeSelectable>[
        _FakeSelectable('a', const <Rect>[Rect.fromLTWH(0, 0, 10, 20)]),
        _FakeSelectable('b', const <Rect>[Rect.fromLTWH(0, 22, 10, 20)]),
      ]);

      expect(delegate.getSelectedContent()!.plainText, 'a\nb');
    });

    testWidgets('a block after a trailing space is not separated by a second space', (WidgetTester tester) async {
      // All three overlap vertically: same line. The middle one carries no
      // text, so it must not reset the trailing-space state of the first.
      final NewlineJoiningSelectionDelegate delegate = await joined(tester, <_FakeSelectable>[
        _FakeSelectable('a ', const <Rect>[Rect.fromLTWH(0, 0, 10, 20)]),
        _FakeSelectable('', const <Rect>[Rect.fromLTWH(10, 0, 1, 20)]),
        _FakeSelectable('b', const <Rect>[Rect.fromLTWH(11, 0, 10, 20)]),
      ]);

      expect(delegate.getSelectedContent()!.plainText, 'a b');
    });

    testWidgets('an empty stacked selectable is skipped, not emitted as a blank line', (
      WidgetTester tester,
    ) async {
      final NewlineJoiningSelectionDelegate delegate = await joined(tester, <_FakeSelectable>[
        _FakeSelectable('a', const <Rect>[Rect.fromLTWH(0, 0, 10, 20)]),
        _FakeSelectable('', const <Rect>[Rect.fromLTWH(0, 25, 10, 20)]),
        _FakeSelectable('b', const <Rect>[Rect.fromLTWH(0, 50, 10, 20)]),
      ]);

      expect(delegate.getSelectedContent()!.plainText, 'a\n\nb');
    });

    testWidgets('an empty horizontal selectable emits no extra space', (
      WidgetTester tester,
    ) async {
      final NewlineJoiningSelectionDelegate delegate = await joined(tester, <_FakeSelectable>[
        _FakeSelectable('a', const <Rect>[Rect.fromLTWH(0, 0, 10, 20)]),
        _FakeSelectable('', const <Rect>[Rect.fromLTWH(10, 0, 1, 20)]),
        _FakeSelectable('b', const <Rect>[Rect.fromLTWH(11, 0, 10, 20)]),
      ]);

      expect(delegate.getSelectedContent()!.plainText, 'a b');
    });
  });
}

/// A [Selectable] with fixed geometry and text, so a delegate's separator
/// decisions can be driven at exact pixel boundaries.
class _FakeSelectable with Selectable {
  _FakeSelectable(this.text, this._boxes);

  final String text;
  final List<Rect> _boxes;
  final ValueNotifier<SelectionGeometry> _geometry = ValueNotifier<SelectionGeometry>(
    const SelectionGeometry(hasContent: true, status: SelectionStatus.uncollapsed),
  );

  @override
  List<Rect> get boundingBoxes => _boxes;

  @override
  Size get size => const Size(10, 20);

  @override
  int get contentLength => text.length;

  @override
  SelectionGeometry get value => _geometry.value;

  @override
  void addListener(VoidCallback listener) => _geometry.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _geometry.removeListener(listener);

  @override
  SelectedContent? getSelectedContent() => SelectedContent(plainText: text);

  @override
  SelectedContentRange? getSelection() => null;

  @override
  SelectionResult dispatchSelectionEvent(SelectionEvent event) => SelectionResult.none;

  @override
  Matrix4 getTransformTo(RenderObject? ancestor) => Matrix4.identity();

  @override
  void pushHandleLayers(LayerLink? startHandle, LayerLink? endHandle) {}

  @override
  void dispose() => _geometry.dispose();
}
