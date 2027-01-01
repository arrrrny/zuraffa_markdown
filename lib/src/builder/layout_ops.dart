part of '../builder.dart';

mixin _LayoutOps on _MarkdownBuilderBase {
  @override
  void _addParentInlineIfNeeded(String? tag) {
    if (_inlines.isEmpty) {
      _inlines.add(
        _InlineElement(
          tag,
          style: _isInBlockquote ? styleSheet.blockquote : (tag != null ? styleSheet.styles[tag] : null),
        ),
      );
    }
  }

  /// The spacing this block contributes to the gap around it.
  ///
  /// A [MarkdownStyleSheet.blockSpacingByTag] entry wins; otherwise the
  /// historical fallback applies ([MarkdownStyleSheet.listSpacing] inside a
  /// list, then [MarkdownStyleSheet.blockSpacing]).
  double _blockSpacingForTag(String? tag, {required bool inList}) {
    final double fallback =
        (inList ? (styleSheet.listSpacing ?? styleSheet.blockSpacing) : styleSheet.blockSpacing) ?? 0;
    return styleSheet.blockSpacingByTag?[tag] ?? fallback;
  }

  @override
  void _addBlockChild(Widget child, {String? tag}) {
    final _BlockElement parent = _blocks.last;
    if (parent.children.isNotEmpty) {
      final String? parentTag = parent.tag;
      final bool parentIsList = parentTag != null && _isListTag(parentTag);
      final double before = _blockSpacingForTag(parent.lastChildTag, inList: parentIsList);
      final double after = _blockSpacingForTag(tag, inList: parentIsList);
      // Two adjacent margins overlap: the larger wins, like CSS margin collapse.
      parent.children.add(SizedBox(height: before > after ? before : after));
    }
    parent.children.add(child);
    parent.lastChildTag = tag;
    parent.nextListIndex += 1;
  }

  /// Height of one line of body text, used for a preserved blank line.
  @override
  double _lineHeight() {
    return _blankLineHeight ??= () {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: ' ', style: styleSheet.p),
        textDirection: Directionality.maybeOf(delegate.context) ?? TextDirection.ltr,
        textScaler: styleSheet.textScaler ?? MediaQuery.maybeTextScalerOf(delegate.context) ?? TextScaler.noScaling,
      )..layout();
      final double height = painter.height;
      painter.dispose();
      return height;
    }();
  }

  @override
  void _addAnonymousBlockIfNeeded() {
    if (_inlines.isEmpty) {
      return;
    }

    WrapAlignment blockAlignment = WrapAlignment.start;
    TextAlign textAlign = TextAlign.start;
    EdgeInsets textPadding = EdgeInsets.zero;
    // The innermost open block owns this anonymous text: inside a list item
    // that is `li`, not the enclosing `ul`/`ol`; inside a paragraph in a
    // blockquote it is `p`, not `blockquote`. [_currentBlockTag] is only the
    // outermost one, so per-tag spacing keyed on an inner element would never
    // reach its own text.
    final String? blockTag = _blockTagStack.isNotEmpty ? _blockTagStack.last : _currentBlockTag;
    if (_isBlockTag(blockTag)) {
      blockAlignment = _wrapAlignmentForBlockTag(blockTag);
      textAlign = _textAlignForBlockTag(blockTag);
      textPadding = _textPaddingForBlockTag(blockTag);

      if (paddingBuilders.containsKey(blockTag)) {
        textPadding = paddingBuilders[blockTag]!.getPadding();
      }
    }

    // Not `.single`: an unknown container element (e.g. the `div` that
    // `> [!NOTE]` alert syntax produces) can leave more than one inline here,
    // and `.single` threw "Bad state: Too many elements" (#21). Emit one Wrap
    // per inline instead; this preserves the single-element behaviour exactly.
    for (final _InlineElement inline in _inlines) {
      if (inline.children.isNotEmpty) {
        final List<Widget> mergedInlines = _mergeInlineChildren(inline.children, textAlign);
        final Wrap wrap = Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: blockAlignment,
          children: mergedInlines,
        );

        if (textPadding == EdgeInsets.zero) {
          _addBlockChild(wrap, tag: blockTag);
        } else {
          final Padding padding = Padding(padding: textPadding, child: wrap);
          _addBlockChild(padding, tag: blockTag);
        }
      }
    }

    _inlines.clear();
  }

  /// Extracts all spans from an inline element and merges them into a single list
  Iterable<InlineSpan> _getInlineSpansFromSpan(InlineSpan span) {
    // If the span is not a TextSpan or it has no children, return the span
    if (span is! TextSpan || span.children == null) {
      return <InlineSpan>[span];
    }

    // Merge the parent's style underneath the children's: a child with a null
    // style inherits the parent's, and a child style wins wherever it sets a
    // property. The parent's recognizer/semanticsLabel are the fallbacks for
    // children that do not set their own, and nested children are rebuilt with
    // the fully merged style so nothing past depth 1 is dropped. The child's
    // own mouseCursor is carried through (it is non-nullable on TextSpan).
    return span.children!.map((InlineSpan childSpan) {
      if (childSpan is! TextSpan) {
        return childSpan;
      }
      return _rebuildWithParentStyle(
        childSpan,
        parentStyle: span.style,
        parentRecognizer: span.recognizer,
        parentSemanticsLabel: span.semanticsLabel,
      );
    });
  }

  /// Rebuilds [span] with [parentStyle] merged underneath its own style and
  /// [parentRecognizer]/[parentSemanticsLabel] as its fallbacks, recursing
  /// into its children so every descendant carries the fully merged style.
  /// Structure (text, children) is preserved. The child's own `mouseCursor` is
  /// carried as-is: it is non-nullable on [TextSpan] in this Flutter (a span
  /// constructed without one already resolves to its effective cursor), so
  /// there is no null to fall back from.
  TextSpan _rebuildWithParentStyle(
    TextSpan span, {
    required TextStyle? parentStyle,
    required GestureRecognizer? parentRecognizer,
    required String? parentSemanticsLabel,
  }) {
    final TextStyle? merged = parentStyle == null ? span.style : parentStyle.merge(span.style);
    final GestureRecognizer? recognizer = span.recognizer ?? parentRecognizer;
    final String? semanticsLabel = span.semanticsLabel ?? parentSemanticsLabel;
    final List<InlineSpan>? children = span.children?.map((InlineSpan child) {
      if (child is! TextSpan) {
        return child;
      }
      return _rebuildWithParentStyle(
        child,
        parentStyle: merged,
        parentRecognizer: recognizer,
        parentSemanticsLabel: semanticsLabel,
      );
    }).toList();
    return TextSpan(
      text: span.text,
      recognizer: recognizer,
      mouseCursor: span.mouseCursor,
      semanticsLabel: semanticsLabel,
      style: merged,
      children: children,
    );
  }

  // Accesses the TextSpan property correctly depending on the widget type.
  // Returns null if not a valid (text) widget.
  @override
  InlineSpan? _getInlineSpanFromText(Widget widget) => switch (widget) {
    SelectableText() => widget.textSpan,
    Text() => widget.textSpan,
    RichText() => widget.text,
    _LinkTapTarget() => widget.textSpan,
    _ => null,
  };

  /// Merges adjacent [TextSpan] children.
  /// Also forces a specific [TextAlign] regardless of merging.
  /// This is essential for table column alignment, since desired column alignment
  /// is discovered after the text widgets have been created. This function is the
  /// last chance to enforce the desired column alignment in the texts.
  @override
  List<Widget> _mergeInlineChildren(List<Widget> children, TextAlign? textAlign) {
    final bool hasText = children.any((Widget child) => _getInlineSpanFromText(child) != null);
    if (!hasText) {
      // Nothing to merge with: standalone widgets (e.g. a lone image) keep
      // their own layout.
      return children;
    }

    // Every inline child is folded into ONE text span: text children keep
    // their spans, and non-text widgets become WidgetSpans. Keeping them as
    // sibling Wrap children let the Wrap re-flow a paragraph into separate
    // pieces depending on the available width (issue #50).
    final List<InlineSpan> spans = <InlineSpan>[];
    for (final Widget child in children) {
      final InlineSpan? currentSpan = _getInlineSpanFromText(child);
      if (currentSpan != null) {
        spans.addAll(_getInlineSpansFromSpan(currentSpan));
      } else {
        spans.add(WidgetSpan(child: child, alignment: PlaceholderAlignment.middle));
      }
    }

    final List<InlineSpan> mergedSpans = _mergeSimilarTextSpans(spans);
    if (mergedSpans.isEmpty) {
      return <Widget>[];
    }

    final InlineSpan first = mergedSpans.first;
    final TextSpan textSpan = (mergedSpans.length == 1 && first is TextSpan) ? first : TextSpan(children: mergedSpans);
    return <Widget>[_buildRichText(textSpan, textAlign: textAlign)];
  }

  @override
  TextAlign _textAlignForBlockTag(String? blockTag) {
    final WrapAlignment wrapAlignment = _wrapAlignmentForBlockTag(blockTag);
    switch (wrapAlignment) {
      case WrapAlignment.start:
        return TextAlign.start;
      case WrapAlignment.center:
        return TextAlign.center;
      case WrapAlignment.end:
        return TextAlign.end;
      case WrapAlignment.spaceAround:
        return TextAlign.justify;
      case WrapAlignment.spaceBetween:
        return TextAlign.justify;
      case WrapAlignment.spaceEvenly:
        return TextAlign.justify;
    }
  }

  WrapAlignment _wrapAlignmentForBlockTag(String? blockTag) {
    switch (blockTag) {
      case 'p':
        return styleSheet.textAlign;
      case 'h1':
        return styleSheet.h1Align;
      case 'h2':
        return styleSheet.h2Align;
      case 'h3':
        return styleSheet.h3Align;
      case 'h4':
        return styleSheet.h4Align;
      case 'h5':
        return styleSheet.h5Align;
      case 'h6':
        return styleSheet.h6Align;
      case 'ul':
        return styleSheet.unorderedListAlign;
      case 'ol':
        return styleSheet.orderedListAlign;
      case 'blockquote':
        return styleSheet.blockquoteAlign;
      case 'pre':
        return styleSheet.codeblockAlign;
      case 'hr':
        break;
      case 'li':
        break;
    }
    return WrapAlignment.start;
  }

  EdgeInsets _textPaddingForBlockTag(String? blockTag) {
    switch (blockTag) {
      case 'p':
        return styleSheet.pPadding ?? EdgeInsets.zero;
      case 'h1':
        return styleSheet.h1Padding ?? EdgeInsets.zero;
      case 'h2':
        return styleSheet.h2Padding ?? EdgeInsets.zero;
      case 'h3':
        return styleSheet.h3Padding ?? EdgeInsets.zero;
      case 'h4':
        return styleSheet.h4Padding ?? EdgeInsets.zero;
      case 'h5':
        return styleSheet.h5Padding ?? EdgeInsets.zero;
      case 'h6':
        return styleSheet.h6Padding ?? EdgeInsets.zero;
    }
    return EdgeInsets.zero;
  }

  /// Combine text spans with equivalent properties into a single span.
  List<InlineSpan> _mergeSimilarTextSpans(List<InlineSpan> textSpans) {
    if (textSpans.length < 2) {
      return textSpans;
    }

    final List<InlineSpan> mergedSpans = <InlineSpan>[];

    for (int index = 1; index < textSpans.length; index++) {
      final InlineSpan previous = mergedSpans.isEmpty ? textSpans.first : mergedSpans.removeLast();
      final InlineSpan nextChild = textSpans[index];

      final bool previousIsTextSpan = previous is TextSpan;
      final bool nextIsTextSpan = nextChild is TextSpan;
      if (!previousIsTextSpan || !nextIsTextSpan) {
        mergedSpans.addAll(<InlineSpan>[previous, nextChild]);
        continue;
      }

      final bool matchStyle =
          nextChild.recognizer == previous.recognizer &&
          nextChild.semanticsLabel == previous.semanticsLabel &&
          nextChild.style == previous.style &&
          // Never merge spans that carry nested children (merging would drop
          // them) or differing mouse cursors (merging would drop one).
          previous.children == null &&
          nextChild.children == null &&
          nextChild.mouseCursor == previous.mouseCursor;

      if (matchStyle) {
        mergedSpans.add(
          TextSpan(
            text: previous.toPlainText() + nextChild.toPlainText(),
            recognizer: previous.recognizer,
            semanticsLabel: previous.semanticsLabel,
            style: previous.style,
            mouseCursor: previous.mouseCursor,
          ),
        );
      } else {
        mergedSpans.addAll(<InlineSpan>[previous, nextChild]);
      }
    }

    // When the mergered spans compress into a single TextSpan return just that
    // TextSpan, otherwise bundle the set of TextSpans under a single parent.
    return mergedSpans;
  }

  bool _hasWidgetSpan(InlineSpan span) {
    if (span is WidgetSpan) {
      return true;
    }
    return span is TextSpan && (span.children?.any(_hasWidgetSpan) ?? false);
  }

  /// Returns [strut] with [StrutStyle.forceStrutHeight] cleared, keeping every
  /// other property. [StrutStyle] has no `copyWith`.
  StrutStyle _relaxedStrut(StrutStyle strut) => StrutStyle(
    fontFamily: strut.fontFamily,
    fontFamilyFallback: strut.fontFamilyFallback,
    fontSize: strut.fontSize,
    height: strut.height,
    leadingDistribution: strut.leadingDistribution,
    leading: strut.leading,
    fontWeight: strut.fontWeight,
    fontStyle: strut.fontStyle,
    forceStrutHeight: false,
    debugLabel: strut.debugLabel,
  );

  @override
  Widget _buildRichText(TextSpan text, {TextAlign? textAlign}) {
    //Adding a unique key prevents the problem of using the same link handler for text spans with the same text
    final Key k = UniqueKey();
    // Keep a consistent line height within each text block, derived from the
    // span's own base style so headers/blockquotes keep their correct height
    // while mixed font weights within a block no longer shift line height.
    // Callers can opt out and keep the strut as a minimum line height instead.
    // A stylesheet strut, when supplied, replaces the derived one verbatim so
    // callers fully control the minimum line height (issue #65).
    final TextStyle? baseStyle = text.style ?? styleSheet.p;
    // An inline widget may be taller than the strut; forcing the strut height
    // would clip it. The guard applies to a supplied strut as well: the
    // MarkdownBody.forceStrutHeight contract is that the strut is never forced
    // for a block containing a WidgetSpan.
    final bool hasWidgetSpan = _hasWidgetSpan(text);
    final StrutStyle? customStrut = styleSheet.strutStyle;
    final StrutStyle? strutStyle = customStrut != null
        ? (hasWidgetSpan ? _relaxedStrut(customStrut) : customStrut)
        : baseStyle != null
        ? StrutStyle(
            fontFamily: baseStyle.fontFamily,
            fontSize: baseStyle.fontSize ?? styleSheet.p?.fontSize,
            height: baseStyle.height ?? styleSheet.p?.height,
            leading: 0,
            forceStrutHeight: forceStrutHeight && !hasWidgetSpan,
          )
        : null;
    final Widget textWidget;
    if (selectable && !selectionArea) {
      textWidget = SelectableText.rich(
        text,
        textScaler: styleSheet.textScaler,
        textAlign: textAlign ?? TextAlign.start,
        strutStyle: strutStyle,
        // SelectableText has no overflow parameter: maxLines is forwarded,
        // overflow is intentionally dropped on this path (see Text.rich below).
        maxLines: maxLines,
        onSelectionChanged: onSelectionChanged != null
            ? (TextSelection selection, SelectionChangedCause? cause) =>
                  onSelectionChanged!(text.toPlainText(), selection, cause)
            : null,
        onTap: onTapText,
        contextMenuBuilder: contextMenuBuilder,
        selectionControls: selectionControls,
        key: k,
      );
    } else {
      textWidget = Text.rich(
        text,
        textScaler: styleSheet.textScaler,
        textAlign: textAlign ?? TextAlign.start,
        strutStyle: strutStyle,
        maxLines: maxLines,
        overflow: overflow,
        key: k,
      );
    }

    // A link the user can tap must meet the platform's minimum interactive
    // dimension; an inert link has no tap target to enlarge and keeps the
    // text's natural layout. The decision is per link run when
    // [isTappableLink] is given, so an anchor-only handler does not enlarge
    // every block that happens to contain an external link.
    final bool wantsLinkTargets = hasLinkTapHandler || isTappableLink != null;
    final List<_LinkSpanRun> linkRuns = wantsLinkTargets
        ? _linkSpanRuns(text).where((_LinkSpanRun run) {
            if (hasLinkTapHandler) {
              return true;
            }
            return isTappableLink!(_linkHrefs[run.hitTarget.recognizer]);
          }).toList()
        : const <_LinkSpanRun>[];
    Widget result = textWidget;
    if (linkRuns.isNotEmpty) {
      result = _LinkTapTarget(
        linkRuns: linkRuns,
        textSpan: text,
        // Reserve the minimum interactive dimension only for a real tap
        // handler. An anchor-only link is widened for hit testing above, but
        // reserving 48px around every block holding a `#fragment` link
        // (footnote back-references, a table of contents) stretches the
        // document's layout far past its natural height.
        child: hasLinkTapHandler
            ? ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: kMinInteractiveDimension,
                  minHeight: kMinInteractiveDimension,
                ),
                // The text stays centred in the reserved box: a symmetric target
                // around the link is the point of the minimum size, and it is the
                // Material convention for tap targets. `centerStart` keeps the text on
                // the reading edge for RTL too.
                child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, child: textWidget),
              )
            : textWidget,
      );
    }

    // Under a shared selection surface there is no per-block SelectableText to
    // carry `onTapText`, so the block's text widget handles the tap itself. A
    // link recognizer inside the span still wins the gesture arena over this
    // ancestor detector.
    if (selectable && selectionArea && onTapText != null) {
      return GestureDetector(onTap: onTapText, child: result);
    }
    return result;
  }
}
