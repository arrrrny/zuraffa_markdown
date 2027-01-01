// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A [StaticSelectionContainerDelegate] that keeps the visual block structure
/// when text from several [Selectable]s is copied.
///
/// The default delegate concatenates every selected child's text with no
/// separator, so copying a multi-block selection under a [SelectionArea]
/// produces one run-on line (flutter/flutter#104548). This delegate joins
/// consecutive blocks using their on-screen geometry: blocks stacked below each
/// other get a newline (a blank line when the vertical gap is large), and
/// selectables laid out side by side on the same line get a space.
///
/// [MarkdownWidget.joinSelectedBlocks] uses it to wrap Markdown content; it can
/// also be passed directly to a [SelectionContainer] around your own content:
///
/// ```dart
/// SelectionArea(
///   child: SelectionContainer(
///     delegate: NewlineJoiningSelectionDelegate(),
///     child: MarkdownBody(data: source),
///   ),
/// )
/// ```
class NewlineJoiningSelectionDelegate extends StaticSelectionContainerDelegate {
  /// Creates a delegate that joins selected blocks with separators.
  ///
  /// [blankLineGap] is the vertical gap above which two stacked blocks are
  /// separated by a blank line instead of a single newline. It defaults to
  /// [defaultBlankLineGap]; pass a value tuned to your stylesheet's block
  /// margins when they are unusually tight or loose.
  NewlineJoiningSelectionDelegate({this.blankLineGap});

  /// How far a block may overlap the previous one vertically and still count
  /// as being on the same line.
  static const double _sameLineTolerance = 3;

  /// The default vertical gap above which two stacked blocks are separated by
  /// a blank line instead of a single newline.
  static const double defaultBlankLineGap = 4;

  /// Overrides [defaultBlankLineGap] for this delegate.
  final double? blankLineGap;

  /// The [Selectable]s registered in this container, in selection order.
  ///
  /// Exposed so a selection host can map joined content back to the blocks
  /// that produced it.
  Iterable<Selectable> get registeredSelectables => selectables;

  @override
  SelectedContent? getSelectedContent() {
    final List<({Selectable selectable, SelectedContent content})> parts =
        <({Selectable selectable, SelectedContent content})>[
          for (final Selectable selectable in selectables)
            if (selectable.getSelectedContent() case final SelectedContent content when content.plainText.isNotEmpty)
              (selectable: selectable, content: content),
        ];
    if (parts.isEmpty) {
      return null;
    }

    final StringBuffer buffer = StringBuffer();
    Rect? previous;
    bool endsWithSpace = false;
    for (final ({Selectable selectable, SelectedContent content}) part in parts) {
      Rect? first;
      Rect? last;
      final List<Rect> boxes = part.selectable.boundingBoxes;
      if (boxes.isNotEmpty) {
        final Matrix4 transform = part.selectable.getTransformTo(null);
        first = MatrixUtils.transformRect(transform, boxes.first);
        last = MatrixUtils.transformRect(transform, boxes.last);
      }

      if (previous != null && first != null) {
        if (first.top >= previous.bottom - _sameLineTolerance) {
          buffer.write(first.top - previous.bottom > (blankLineGap ?? defaultBlankLineGap) ? '\n\n' : '\n');
          endsWithSpace = false;
        } else if (!endsWithSpace) {
          // The blocks overlap vertically, so they are laid out side by side
          // on the same line. A direction-agnostic join: an RTL line lays the
          // next selectable out to the LEFT, so no horizontal comparison can
          // be trusted here.
          buffer.write(' ');
          endsWithSpace = true;
        }
      }

      final String text = part.content.plainText;
      buffer.write(text);
      if (text.isNotEmpty) {
        endsWithSpace = text.endsWith(' ');
      }
      // Reset to null when this part has no bounding boxes: keeping the
      // previous block's rect would compute the next separator against stale
      // geometry.
      previous = last;
    }
    return SelectedContent(plainText: buffer.toString());
  }
}
