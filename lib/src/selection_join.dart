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
  NewlineJoiningSelectionDelegate();

  /// How far a block may overlap the previous one vertically and still count
  /// as being on the same line.
  static const double _sameLineTolerance = 3;

  /// The vertical gap above which two stacked blocks are separated by a blank
  /// line instead of a single newline.
  static const double _blankLineGap = 4;

  @override
  SelectedContent? getSelectedContent() {
    final List<({Selectable selectable, SelectedContent content})> parts =
        <({Selectable selectable, SelectedContent content})>[
          for (final Selectable selectable in selectables)
            if (selectable.getSelectedContent() case final SelectedContent content)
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
          buffer.write(first.top - previous.bottom > _blankLineGap ? '\n\n' : '\n');
          endsWithSpace = false;
        } else if (first.left > previous.right - 1 && !endsWithSpace) {
          buffer.write(' ');
          endsWithSpace = true;
        }
      }

      final String text = part.content.plainText;
      buffer.write(text);
      if (text.isNotEmpty) {
        endsWithSpace = text.endsWith(' ');
      }
      if (last != null) {
        previous = last;
      }
    }
    return SelectedContent(plainText: buffer.toString());
  }
}
