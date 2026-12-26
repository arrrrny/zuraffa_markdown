part of '../builder.dart';

class _ScrollControllerBuilder extends StatefulWidget {
  const _ScrollControllerBuilder({required this.builder, this.child});

  final ValueWidgetBuilder<ScrollController> builder;

  final Widget? child;

  @override
  State<_ScrollControllerBuilder> createState() => _ScrollControllerBuilderState();
}

class _ScrollControllerBuilderState extends State<_ScrollControllerBuilder> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _controller, widget.child);
  }
}

/// One contiguous run of painted text that belongs to a link.
class _LinkSpanRun {
  const _LinkSpanRun({required this.start, required this.end, required this.hitTarget});

  /// Start offset of the run in the painted plain text.
  final int start;

  /// End offset (exclusive) of the run in the painted plain text.
  final int end;

  /// The span carrying the link's gesture recognizer; a hit on the run is
  /// dispatched to it exactly like a hit on the glyphs themselves.
  final TextSpan hitTarget;
}

/// Collects the painted-text runs of [root] that carry a gesture recognizer.
///
/// Offsets follow the painted text, so semantics labels are ignored and
/// placeholder spans (images, inline widgets) count as their single object
/// replacement character.
List<_LinkSpanRun> _linkSpanRuns(InlineSpan root) {
  final List<_LinkSpanRun> runs = <_LinkSpanRun>[];
  int offset = 0;

  void visit(InlineSpan span, TextSpan? recognizerOwner) {
    if (span is TextSpan) {
      final TextSpan? owner = span.recognizer != null ? span : recognizerOwner;
      final String? text = span.text;
      if (text != null) {
        if (owner != null && text.isNotEmpty) {
          runs.add(_LinkSpanRun(start: offset, end: offset + text.length, hitTarget: owner));
        }
        offset += text.length;
      }
      for (final InlineSpan child in span.children ?? const <InlineSpan>[]) {
        visit(child, owner);
      }
    } else {
      final int length = span.toPlainText(includeSemanticsLabels: false).length;
      if (recognizerOwner != null && length > 0) {
        runs.add(_LinkSpanRun(start: offset, end: offset + length, hitTarget: recognizerOwner));
      }
      offset += length;
    }
  }

  visit(root, null);
  return runs;
}

/// Gives every link run in [child] a pointer target of at least
/// [kMinInteractiveDimension] in both axes.
///
/// The painted text does not move: the target is the glyph box grown to the
/// minimum size, shifted to stay inside this widget's bounds. Taps on actual
/// glyphs keep their normal handling, so only empty space around a link is
/// claimed.
class _LinkTapTarget extends SingleChildRenderObjectWidget {
  const _LinkTapTarget({required this.linkRuns, required this.textSpan, required super.child});

  final List<_LinkSpanRun> linkRuns;

  /// The span [child] renders; exposed so the builder can still merge
  /// adjacent text widgets that this wrapper hides.
  final InlineSpan textSpan;

  @override
  _RenderLinkTapTarget createRenderObject(BuildContext context) => _RenderLinkTapTarget(linkRuns);

  @override
  void updateRenderObject(BuildContext context, _RenderLinkTapTarget renderObject) {
    renderObject.linkRuns = linkRuns;
  }
}

class _RenderLinkTapTarget extends RenderProxyBox {
  _RenderLinkTapTarget(this._linkRuns);

  List<_LinkSpanRun> _linkRuns;

  /// Glyph boxes of the laid-out text, cached until the next layout. The
  /// editable's boxes carry its scroll offset, so a scroll also invalidates
  /// them even though it does not relayout this subtree.
  final Map<(RenderBox, TextSelection), List<Rect>> _glyphBoxCache = <(RenderBox, TextSelection), List<Rect>>{};
  double? _cachedEditableOffset;

  set linkRuns(List<_LinkSpanRun> value) {
    _linkRuns = value;
    _glyphBoxCache.clear();
  }

  @override
  void performLayout() {
    super.performLayout();
    _glyphBoxCache.clear();
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final RenderBox? text = _findTextRenderObject();
    if (text == null) {
      return super.hitTestChildren(result, position: position);
    }
    final Matrix4 transform = text.getTransformTo(this);
    // [transform] maps text space to this render object's space; the glyph
    // queries below need the opposite direction.
    final Offset local = text.globalToLocal(localToGlobal(position));

    // Selectable text always claims pointer events (for selection), so the
    // span hit has to be inspected before deciding whether to widen it.
    if (text is RenderEditable) {
      final TextSpan? expanded = _expandedLinkAt(text, transform, position);
      if (text.size.contains(local)) {
        // Add the link entry before the editable's own so it wins the gesture
        // arena, but never over an actual glyph: text keeps its normal
        // handling.
        if (expanded != null && !_isOnGlyph(text, local)) {
          result.add(HitTestEntry(expanded));
        }
        return text.hitTest(result, position: local);
      }
      // Outside the editable itself (in the minimum target's padding) only
      // the widened link target can be hit.
      if (expanded != null) {
        result.add(HitTestEntry(expanded));
        return true;
      }
      return super.hitTestChildren(result, position: position);
    }

    // RenderParagraph claims every position inside its box, so the widened
    // target is consulted before delegating; a hit on an actual glyph keeps
    // the paragraph's own handling.
    if (_isOnGlyph(text, local)) {
      return text.hitTest(result, position: local);
    }
    final TextSpan? target = _expandedLinkAt(text, transform, position);
    if (target != null) {
      result.add(HitTestEntry(target));
      return true;
    }
    return super.hitTestChildren(result, position: position);
  }

  /// The closest link whose minimum-size target contains [position], or null.
  TextSpan? _expandedLinkAt(RenderBox text, Matrix4 transform, Offset position) {
    TextSpan? closest;
    double closestDistance = double.infinity;
    for (final _LinkSpanRun run in _linkRuns) {
      final Iterable<Rect> boxes = _glyphRects(text, TextSelection(baseOffset: run.start, extentOffset: run.end));
      for (final Rect box in boxes) {
        final Rect glyph = MatrixUtils.transformRect(transform, box);
        final Rect target = _expandedRect(glyph);
        if (!target.contains(position)) {
          continue;
        }
        final double distance = (glyph.center - position).distance;
        if (distance < closestDistance) {
          closestDistance = distance;
          closest = run.hitTarget;
        }
      }
    }
    return closest;
  }

  /// [glyph] grown to [kMinInteractiveDimension], shifted to stay in bounds.
  Rect _expandedRect(Rect glyph) {
    final double width = math.min(math.max(glyph.width, kMinInteractiveDimension), size.width);
    final double height = math.min(math.max(glyph.height, kMinInteractiveDimension), size.height);
    final double left = (glyph.center.dx - width / 2).clamp(0.0, math.max(0.0, size.width - width));
    final double top = (glyph.center.dy - height / 2).clamp(0.0, math.max(0.0, size.height - height));
    return Rect.fromLTWH(left, top, width, height);
  }

  /// Whether [local] falls on a painted character of [text].
  ///
  /// Selection boxes are per line, so a whole-text selection reports every
  /// position on a line as "on a glyph" and swallows the widened target of a
  /// link embedded in a sentence. The character under the pointer is resolved
  /// through the text's caret API instead; whitespace counts as empty space
  /// because it paints nothing, so the link may claim it.
  bool _isOnGlyph(RenderBox text, Offset local) {
    final String plain = switch (text) {
      RenderEditable() => text.plainText,
      RenderParagraph() => text.text.toPlainText(includeSemanticsLabels: false),
      _ => '',
    };
    if (plain.isEmpty) {
      return false;
    }
    final TextPosition? position = switch (text) {
      RenderEditable() => text.getPositionForPoint(text.localToGlobal(local)),
      RenderParagraph() => text.getPositionForOffset(local),
      _ => null,
    };
    if (position == null) {
      return false;
    }
    // The caret position can be the boundary after the character under the
    // pointer, so both neighbours are candidates.
    for (final int index in <int>{position.offset, position.offset - 1}) {
      if (index < 0 || index >= plain.length || plain[index].trim().isEmpty) {
        continue;
      }
      if (_glyphRects(
        text,
        TextSelection(baseOffset: index, extentOffset: index + 1),
      ).any((Rect box) => box.contains(local))) {
        return true;
      }
    }
    return false;
  }

  Iterable<Rect> _glyphRects(RenderBox text, TextSelection selection) {
    if (text is RenderEditable) {
      final double pixels = text.offset.pixels;
      if (pixels != _cachedEditableOffset) {
        _cachedEditableOffset = pixels;
        _glyphBoxCache.clear();
      }
    }
    final (RenderBox, TextSelection) key = (text, selection);
    final List<Rect>? cached = _glyphBoxCache[key];
    if (cached != null) {
      return cached;
    }
    final List<Rect> boxes = switch (text) {
      RenderParagraph() => text.getBoxesForSelection(selection).map((TextBox box) => box.toRect()).toList(),
      RenderEditable() => text.getBoxesForSelection(selection).map((TextBox box) => box.toRect()).toList(),
      _ => const <Rect>[],
    };
    _glyphBoxCache[key] = boxes;
    return boxes;
  }

  /// The paragraph or editable laid out in this subtree, if any.
  RenderBox? _findTextRenderObject() {
    RenderBox? found;
    void visit(RenderObject object) {
      if (found != null) {
        return;
      }
      if (object is RenderParagraph || object is RenderEditable) {
        found = object as RenderBox;
        return;
      }
      object.visitChildren(visit);
    }

    final RenderBox? root = child;
    if (root != null) {
      visit(root);
    }
    return found;
  }
}
