part of '../widget.dart';

/// Scrolls the enclosing viewport to a heading registered by the last parse,
/// and resolves the `[text](#fragment)` links that target one.
///
/// The anchor ids and their top-level block indices are registered by the
/// builder during a parse; this helper owns them and the scroll generation
/// counter that cancels an in-flight reveal when a newer tap or reparse
/// supersedes it. Extracted from [_MarkdownWidgetState] to keep that class
/// under the 600-LOC cap; the members are verbatim moves and the behaviour is
/// unchanged.
class _AnchorScroller {
  // Heading anchor ids registered by the last parse, with the key of each
  // heading's block widget and the index of its top-level block in the list.
  final Map<String, GlobalKey> _anchorKeys = <String, GlobalKey>{};
  final Map<String, int> _anchorIndices = <String, int>{};
  // A newer anchor tap cancels the scroll search of an older one.
  int _anchorScrollGeneration = 0;

  /// The anchor id -> heading key map, handed to the builder so a parse can
  /// register the headings it lays out.
  Map<String, GlobalKey> get anchorKeys => _anchorKeys;

  /// The anchor id -> top-level block index map, handed to the builder for
  /// the lazy-list reveal binary search.
  Map<String, int> get anchorIndices => _anchorIndices;

  /// Drops every registration and invalidates any in-flight reveal, the
  /// per-reparse reset the state performs before re-parsing.
  void reset() {
    _anchorScrollGeneration++;
    _anchorKeys.clear();
    _anchorIndices.clear();
  }

  /// Handles a tapped `#fragment` link, returning true when it was an anchor.
  ///
  /// A fragment that matches no heading returns false so the caller's
  /// [onTapLink]-style fallback keeps receiving it, exactly as before anchor
  /// support existed.
  bool handleTap(
    String? href, {
    required bool anchorLinks,
    required BuildContext context,
    required bool Function() isMounted,
  }) {
    if (!anchorLinks || href == null || !href.startsWith('#')) {
      return false;
    }
    final String fragment = _decodeFragment(href.substring(1));
    final String? anchor = _anchorFor(fragment);
    if (anchor == null) {
      return false;
    }
    final GlobalKey? key = _anchorKeys[anchor];
    if (key == null) {
      return false;
    }
    if (key.currentContext == null && !_anchorIndices.containsKey(anchor)) {
      // Unreachable in this layout: leave the tap to the caller rather than
      // swallowing it.
      return false;
    }
    unawaited(_scrollToAnchor(anchor, context: context, isMounted: isMounted));
    return true;
  }

  String _decodeFragment(String fragment) {
    try {
      return Uri.decodeComponent(fragment);
    } on ArgumentError {
      return fragment;
    } on FormatException {
      return fragment;
    }
  }

  /// Resolves a link fragment to a registered anchor id.
  ///
  /// Exact ids win. A fragment written like the heading text
  /// (`#Subsection A`) or in another case still resolves, because the id is
  /// then regenerated with the same GitHub-style rules the heading used.
  String? _anchorFor(String fragment) {
    if (fragment.isEmpty) {
      return null;
    }
    final List<String> candidates = <String>{
      fragment,
      fragment.toLowerCase(),
      markdownAnchorId(fragment),
    }.where((String candidate) => candidate.isNotEmpty).toList();
    for (final String candidate in candidates) {
      if (_anchorKeys.containsKey(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  Future<void> _scrollToAnchor(
    String anchor, {
    required BuildContext context,
    required bool Function() isMounted,
  }) async {
    final GlobalKey? key = _anchorKeys[anchor];
    if (key == null) {
      return;
    }
    final int generation = ++_anchorScrollGeneration;
    if (key.currentContext == null) {
      await _revealAnchor(anchor, key, generation, context: context, isMounted: isMounted);
      if (!isMounted() || generation != _anchorScrollGeneration) {
        return;
      }
    }
    final BuildContext? target = key.currentContext;
    if (target == null || !target.mounted) {
      return;
    }
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: 0.0,
    );
  }

  /// Scrolls a lazily laid out list until the heading with [anchor] is built.
  ///
  /// [Markdown] puts its blocks in a [ListView], which only builds the
  /// children near the viewport, so a heading far off screen has no context
  /// to reveal. The index of the heading in that list is known, and the range
  /// of built indices is readable from the list's render sliver, so a binary
  /// search over the scroll offset finds an offset where the heading is built;
  /// [Scrollable.ensureVisible] then finishes the job precisely.
  Future<void> _revealAnchor(
    String anchor,
    GlobalKey key,
    int generation, {
    required BuildContext context,
    required bool Function() isMounted,
  }) async {
    final int? targetIndex = _anchorIndices[anchor];
    final ScrollableState? scrollable = _anchorScrollable(context);
    if (targetIndex == null || scrollable == null) {
      return;
    }
    final ScrollPosition position = scrollable.position;
    if (!position.hasContentDimensions) {
      return;
    }
    // A search that cannot reveal the heading must not leave the user at an
    // arbitrary offset halfway through the list.
    final double original = position.pixels;
    double low = position.minScrollExtent;
    double high = position.maxScrollExtent;
    bool revealed = false;
    try {
      for (int attempt = 0; attempt < 24 && high - low > 1; attempt++) {
        double probe = (low + high) / 2;
        // The built children give the list's average extent, which estimates
        // the target's offset far better than the midpoint and usually ends
        // the search in a couple of frames.
        final (int, int, double, double)? before = _builtIndexRange(scrollable);
        if (before != null && before.$2 > before.$1) {
          final double average = (before.$4 - before.$3) / (before.$2 - before.$1 + 1);
          final double estimate = before.$3 + (targetIndex - before.$1) * average;
          if (estimate > low && estimate < high) {
            probe = estimate;
          }
        }
        position.jumpTo(probe);
        await WidgetsBinding.instance.endOfFrame;
        if (!isMounted() || generation != _anchorScrollGeneration) {
          return;
        }
        if (key.currentContext != null) {
          revealed = true;
          return;
        }
        final (int, int, double, double)? built = _builtIndexRange(scrollable);
        if (built == null) {
          return;
        }
        if (targetIndex < built.$1) {
          high = position.pixels;
        } else if (targetIndex > built.$2) {
          low = position.pixels;
        } else {
          // Built: wait one more layout pass so its context attaches before
          // deciding whether to roll back in finally.
          await WidgetsBinding.instance.endOfFrame;
          if (!isMounted() || generation != _anchorScrollGeneration) {
            return;
          }
          if (key.currentContext != null) {
            revealed = true;
          }
          return;
        }
      }
    } finally {
      if (!revealed && key.currentContext == null && isMounted() && generation == _anchorScrollGeneration) {
        position.jumpTo(original);
      }
    }
  }

  /// The vertical scrollable the anchors live in.
  ///
  /// A scroll view built by this widget (the [Markdown] list) is preferred over
  /// an ancestor; [MarkdownBody] has none of its own, so it uses the enclosing
  /// scroll view, if any. Horizontal code-block and table scroll views are
  /// skipped.
  ScrollableState? _anchorScrollable(BuildContext context) {
    final ScrollableState? inner = _findDescendantScrollable(context);
    if (inner != null) {
      return inner;
    }
    final ScrollableState? ancestor = Scrollable.maybeOf(context);
    if (ancestor != null && axisDirectionToAxis(ancestor.axisDirection) == Axis.vertical) {
      return ancestor;
    }
    return null;
  }

  ScrollableState? _findDescendantScrollable(BuildContext root) {
    ScrollableState? found;
    void visit(Element element) {
      if (found != null) {
        return;
      }
      if (element is StatefulElement && element.state is ScrollableState) {
        final ScrollableState candidate = element.state as ScrollableState;
        if (axisDirectionToAxis(candidate.axisDirection) == Axis.vertical) {
          found = candidate;
          return;
        }
      }
      element.visitChildElements(visit);
    }

    (root as Element).visitChildElements(visit);
    return found;
  }

  /// The lowest and highest child index the list behind [scrollable] has
  /// built, with the leading edge of the first and the trailing edge of the
  /// last, so the list's average child extent is available.
  (int, int, double, double)? _builtIndexRange(ScrollableState scrollable) {
    RenderSliverMultiBoxAdaptor? sliver;
    void visit(Element element) {
      if (sliver != null) {
        return;
      }
      final RenderObject? renderObject = element.renderObject;
      if (renderObject is RenderSliverMultiBoxAdaptor) {
        sliver = renderObject;
        return;
      }
      element.visitChildElements(visit);
    }

    (scrollable.context as Element).visitChildElements(visit);
    final RenderSliverMultiBoxAdaptor? found = sliver;
    if (found == null) {
      return null;
    }
    int? first;
    int? last;
    RenderBox? firstBox;
    RenderBox? lastBox;
    RenderBox? child = found.firstChild;
    while (child != null) {
      final int? index = (child.parentData! as SliverMultiBoxAdaptorParentData).index;
      if (index != null) {
        final int? currentFirst = first;
        final int? currentLast = last;
        if (currentFirst == null || index < currentFirst) {
          first = index;
          firstBox = child;
        }
        if (currentLast == null || index > currentLast) {
          last = index;
          lastBox = child;
        }
      }
      child = found.childAfter(child);
    }
    if (first == null || last == null || firstBox == null || lastBox == null) {
      return null;
    }
    final double? firstOffset = (firstBox.parentData! as SliverMultiBoxAdaptorParentData).layoutOffset;
    final double? lastOffset = (lastBox.parentData! as SliverMultiBoxAdaptorParentData).layoutOffset;
    if (firstOffset == null || lastOffset == null) {
      return null;
    }
    return (first, last, firstOffset, lastOffset + lastBox.size.height);
  }
}
