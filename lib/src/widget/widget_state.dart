part of '../widget.dart';

class _MarkdownWidgetState extends State<MarkdownWidget> implements MarkdownBuilderDelegate {
  List<Widget>? _children;
  final List<GestureRecognizer> _recognizers = <GestureRecognizer>[];
  NewlineJoiningSelectionDelegate? _selectionDelegate;
  MarkdownStyleSheet? _lastFallbackStyleSheet;
  bool? _lastSelectionArea;
  // Resolving a selectable's paragraph text walks its render subtree, and
  // selection callbacks fire on every drag update, so the result is cached for
  // the lifetime of one parse.
  final Map<Selectable, String> _plainTextCache = <Selectable, String>{};
  // Heading anchor ids, their block indices and the scroll generation that
  // cancels an in-flight reveal live in the extracted _AnchorScroller helper.
  final _AnchorScroller _anchor = _AnchorScroller();

  @override
  void initState() {
    super.initState();
    if (_needsSelectionDelegate) {
      _selectionDelegate = NewlineJoiningSelectionDelegate();
    }
  }

  /// The joining delegate is needed both for the explicit
  /// [MarkdownWidget.joinSelectedBlocks] opt-in and for the shared selection
  /// surface that [MarkdownWidget.selectable] builds.
  bool get _needsSelectionDelegate => widget.joinSelectedBlocks || widget.selectable;

  /// Whether [MarkdownWidget.selectable] content is rendered for a single
  /// selection surface instead of one [SelectableText] per block.
  ///
  /// A custom context menu is an editable-text toolbar, which only a
  /// [SelectableText] can host, so it keeps the legacy per-block
  /// implementation. A bare tree (no [Overlay], which [SelectableRegion]
  /// requires) also keeps it, so selection keeps working outside an app shell.
  /// An ancestor selection surface (a [SelectionArea] or a bare
  /// [SelectableRegion]) already owns selection for this subtree, and nesting
  /// a second region would partition it: the outer surface could neither
  /// extend a selection into the Markdown nor report it through its
  /// `onSelectionChanged`. In that case the Markdown joins the ancestor
  /// surface instead.
  bool get _usesSelectableRegion =>
      widget.selectable &&
      (widget.contextMenuBuilder == null ||
          identical(widget.contextMenuBuilder, MarkdownWidget._defaultContextMenuBuilder)) &&
      sdk_material.Overlay.maybeOf(context) != null &&
      !_hasAncestorSelectionSurface;

  /// Whether an interactive selection surface above this widget already owns
  /// selection (the [SelectableRegion] that [SelectionArea] builds, or a bare
  /// one).
  ///
  /// An enabled [SelectionContainer] alone is not such a surface: an inert
  /// container registers a delegate but cannot drive pointer selection, so
  /// treating it as one would drop this widget's own [SelectableRegion] for
  /// nothing.
  bool get _hasAncestorSelectionSurface => context.findAncestorStateOfType<SelectableRegionState>() != null;

  /// Whether text is laid out for a shared selection surface, either the one
  /// this widget builds or an ancestor's.
  bool get _selectionArea => _usesSelectableRegion || (widget.selectable && _hasAncestorSelectionSurface);

  @override
  void didChangeDependencies() {
    // Reparenting deactivates and reactivates the element, and activation
    // calls didChangeDependencies even though nothing the parse depends on
    // changed. Reparsing there disposes the link recognizers that may still
    // be tracking an in-flight pointer, so only reparse when the resolved
    // inputs actually differ.
    final MarkdownStyleSheet fallbackStyleSheet = kFallbackStyle(context, widget.styleSheetTheme);
    final bool selectionArea = _selectionArea;
    if (_children == null || fallbackStyleSheet != _lastFallbackStyleSheet || selectionArea != _lastSelectionArea) {
      _parseMarkdown();
    }
    super.didChangeDependencies();
  }

  /// [md.ExtensionSet] does not override `==`, so comparing two sets by
  /// identity would re-parse whenever a caller builds one inline in `build()`.
  static bool _sameExtensionSet(md.ExtensionSet a, md.ExtensionSet b) =>
      identical(a, b) ||
      (listEquals(a.blockSyntaxes, b.blockSyntaxes) && listEquals(a.inlineSyntaxes, b.inlineSyntaxes));

  @override
  void didUpdateWidget(MarkdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data != oldWidget.data ||
        widget.styleSheet != oldWidget.styleSheet ||
        widget.selectable != oldWidget.selectable ||
        widget.forceStrutHeight != oldWidget.forceStrutHeight ||
        widget.contextMenuBuilder != oldWidget.contextMenuBuilder ||
        widget.relaxedEmphasis != oldWidget.relaxedEmphasis ||
        widget.anchorLinks != oldWidget.anchorLinks ||
        widget.selectionControls != oldWidget.selectionControls ||
        widget.maxLines != oldWidget.maxLines ||
        widget.overflow != oldWidget.overflow ||
        !_sameExtensionSet(
          widget.extensionSet ?? md.ExtensionSet.gitHubFlavored,
          oldWidget.extensionSet ?? md.ExtensionSet.gitHubFlavored,
        ) ||
        !listEquals(widget.blockSyntaxes, oldWidget.blockSyntaxes) ||
        !listEquals(widget.inlineSyntaxes, oldWidget.inlineSyntaxes) ||
        widget.styleSheetTheme != oldWidget.styleSheetTheme ||
        widget.syntaxHighlighter != oldWidget.syntaxHighlighter ||
        widget.softLineBreak != oldWidget.softLineBreak ||
        widget.fitContent != oldWidget.fitContent ||
        widget.listItemCrossAxisAlignment != oldWidget.listItemCrossAxisAlignment ||
        widget.imageDirectory != oldWidget.imageDirectory ||
        widget.imageBuilder != oldWidget.imageBuilder ||
        widget.imageErrorBuilder != oldWidget.imageErrorBuilder ||
        widget.videoBuilder != oldWidget.videoBuilder ||
        widget.checkboxBuilder != oldWidget.checkboxBuilder ||
        widget.bulletBuilder != oldWidget.bulletBuilder ||
        !mapEquals(widget.builders, oldWidget.builders) ||
        !mapEquals(widget.paddingBuilders, oldWidget.paddingBuilders) ||
        (widget.onTapLink != null) != (oldWidget.onTapLink != null) ||
        widget.onTapText != oldWidget.onTapText ||
        widget.onSelectionChanged != oldWidget.onSelectionChanged) {
      _parseMarkdown();
    }
    if (_needsSelectionDelegate != (oldWidget.joinSelectedBlocks || oldWidget.selectable)) {
      if (_needsSelectionDelegate) {
        _selectionDelegate ??= NewlineJoiningSelectionDelegate();
      } else {
        _selectionDelegate?.dispose();
        _selectionDelegate = null;
      }
    }
  }

  @override
  void dispose() {
    _selectionDelegate?.dispose();
    _disposeRecognizers();
    super.dispose();
  }

  void _parseMarkdown() {
    _plainTextCache.clear();
    // A reparse rebuilds every anchor key, so an in-flight reveal must stop
    // rather than keep jumping the list with a key that can no longer attach.
    _anchor.reset();
    final MarkdownStyleSheet fallbackStyleSheet = kFallbackStyle(context, widget.styleSheetTheme);
    final MarkdownStyleSheet styleSheet = fallbackStyleSheet.merge(widget.styleSheet);
    final bool selectionArea = _selectionArea;
    _lastFallbackStyleSheet = fallbackStyleSheet;
    _lastSelectionArea = selectionArea;

    _disposeRecognizers();

    final md.Document document = md.Document(
      // The thematic-break syntax is registered after the caller's syntaxes
      // but ahead of the standard ones, so a rule line wins over the setext
      // header it would otherwise become without shadowing caller syntaxes.
      blockSyntaxes: <md.BlockSyntax>[...?widget.blockSyntaxes, const _ThematicBreakSyntax(), const _BlankLineSyntax()],
      // The `<br>` syntax goes before the extension set so it wins over
      // [md.InlineHtmlSyntax], which would otherwise pass the tag through as
      // literal text.
      inlineSyntaxes: <md.InlineSyntax>[
        ...?widget.inlineSyntaxes,
        _BrSyntax(),
        _AsteriskRunSyntax(),
        if (widget.relaxedEmphasis) _RelaxedStrongEmphasisSyntax(),
      ],
      extensionSet: widget.extensionSet ?? md.ExtensionSet.gitHubFlavored,
      encodeHtml: false,
    );

    // Parse the source Markdown data into nodes of an Abstract Syntax Tree.
    // Extra blank lines are preserved first: the Markdown parser treats every
    // run of blank lines as a single block separator, so three or four
    // newlines would otherwise render exactly like two.
    final List<String> lines = _withPreservedBlankLines(const LineSplitter().convert(widget.data));
    final List<md.Node> astNodes = document.parseLines(lines);

    // Configure a Markdown widget builder to traverse the AST nodes and
    // create a widget tree based on the elements.
    final MarkdownBuilder builder = MarkdownBuilder(
      delegate: this,
      selectable: widget.selectable,
      styleSheet: styleSheet,
      imageDirectory: widget.imageDirectory,
      imageBuilder: widget.imageBuilder,
      imageErrorBuilder: widget.imageErrorBuilder,
      videoBuilder: widget.videoBuilder,
      checkboxBuilder: widget.checkboxBuilder,
      bulletBuilder: widget.bulletBuilder,
      builders: widget.builders,
      paddingBuilders: widget.paddingBuilders,
      fitContent: widget.fitContent,
      listItemCrossAxisAlignment: widget.listItemCrossAxisAlignment,
      onSelectionChanged: widget.onSelectionChanged,
      onTapText: widget.onTapText,
      forceStrutHeight: widget.forceStrutHeight,
      contextMenuBuilder: widget.contextMenuBuilder,
      selectionControls: widget.selectionControls,
      selectionArea: selectionArea,
      softLineBreak: widget.softLineBreak,
      hasLinkTapHandler: widget.onTapLink != null,
      isTappableLink: widget.anchorLinks ? (String? href) => href != null && href.startsWith('#') : null,
      anchorKeys: widget.anchorLinks ? _anchor.anchorKeys : null,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );

    _children = builder.build(astNodes);
    _anchor.anchorIndices.addAll(builder.anchorIndices);
  }

  void _disposeRecognizers() {
    if (_recognizers.isEmpty) {
      return;
    }
    final List<GestureRecognizer> localRecognizers = List<GestureRecognizer>.from(_recognizers);
    _recognizers.clear();
    for (final GestureRecognizer recognizer in localRecognizers) {
      recognizer.dispose();
    }
  }

  @override
  GestureRecognizer createLink(String text, String? href, String title) {
    final TapGestureRecognizer recognizer = TapGestureRecognizer()
      ..onTap = () {
        if (_anchor.handleTap(href, anchorLinks: widget.anchorLinks, context: context, isMounted: () => mounted)) {
          return;
        }
        if (widget.onTapLink != null) {
          widget.onTapLink!(text, href, title);
        }
      };
    _recognizers.add(recognizer);
    return recognizer;
  }

  @override
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code) {
    code = code.replaceAll(RegExp(r'\n$'), '');
    if (widget.syntaxHighlighter != null) {
      return widget.syntaxHighlighter!.format(code);
    }
    return TextSpan(style: styleSheet.code, text: code);
  }

  @override
  Widget build(BuildContext context) {
    Widget child = widget.build(context, _children);
    if (_selectionDelegate != null) {
      child = SelectionContainer(delegate: _selectionDelegate!, child: child);
    }
    if (!_usesSelectableRegion) {
      return child;
    }
    return SelectableRegion(
      selectionControls: _selectionControls(),
      magnifierConfiguration: TextMagnifier.adaptiveMagnifierConfiguration,
      // A null builder means "suppress the context menu" for this widget, but
      // [SelectableRegion] force-unwraps its builder when a toolbar is shown,
      // so suppression is an empty widget instead of null.
      contextMenuBuilder: widget.contextMenuBuilder == null
          ? (BuildContext context, SelectableRegionState selectableRegionState) => const SizedBox.shrink()
          : _buildSelectionContextMenu,
      onSelectionChanged: widget.onSelectionChanged == null ? null : _onSelectionChanged,
      child: child,
    );
  }

  /// Platform-adaptive selection handles, mirroring what [SelectionArea] picks,
  /// unless the caller supplied their own controls.
  TextSelectionControls _selectionControls() {
    return widget.selectionControls ??
        switch (defaultTargetPlatform) {
          TargetPlatform.android || TargetPlatform.fuchsia => materialTextSelectionHandleControls,
          TargetPlatform.linux || TargetPlatform.windows => desktopTextSelectionHandleControls,
          TargetPlatform.iOS => cupertinoTextSelectionHandleControls,
          TargetPlatform.macOS => cupertinoDesktopTextSelectionHandleControls,
        };
  }

  /// Builds the selection toolbar for whichever Material family this tree uses.
  ///
  /// Same family discriminator as [MarkdownWidget._defaultContextMenuBuilder]:
  /// the ancestor [Theme] widget, since both families fall back to a default
  /// theme when none is present.
  Widget _buildSelectionContextMenu(BuildContext context, SelectableRegionState selectableRegionState) {
    if (context.findAncestorWidgetOfExactType<sdk_material.Theme>() != null) {
      return sdk_material.AdaptiveTextSelectionToolbar.selectableRegion(selectableRegionState: selectableRegionState);
    }
    return AdaptiveTextSelectionToolbar.selectableRegion(selectableRegionState: selectableRegionState);
  }

  /// Reports a shared-surface selection through the per-block callback.
  ///
  /// Each selected block is reported with its own full text and the selection
  /// of that text, matching what the legacy per-[SelectableText] path reported.
  /// The selection cause is not available from [SelectableRegion], so it is
  /// null. A selection the delegate cannot attribute falls back to the joined
  /// content.
  void _onSelectionChanged(SelectedContent? content) {
    final MarkdownOnSelectionChangedCallback? callback = widget.onSelectionChanged;
    if (callback == null || content == null || content.plainText.isEmpty) {
      return;
    }

    bool reported = false;
    final NewlineJoiningSelectionDelegate? delegate = _selectionDelegate;
    if (delegate != null) {
      for (final Selectable selectable in delegate.registeredSelectables) {
        final SelectedContent? part = selectable.getSelectedContent();
        if (part == null || part.plainText.isEmpty) {
          continue;
        }
        String fullText = _plainTextOf(selectable, part.plainText);
        final SelectedContentRange? range = selectable.getSelection();
        // Bounds alone do not prove the offsets belong to [fullText]: an
        // aggregated selectable (a scroll view container, for example)
        // returns offsets into its aggregated content, which can fit inside
        // the first paragraph's length while pointing at different text.
        final bool rangeFits =
            range != null &&
            range.startOffset >= 0 &&
            range.endOffset <= fullText.length &&
            range.startOffset <= range.endOffset &&
            fullText.substring(range.startOffset, range.endOffset) == part.plainText;
        if (!rangeFits) {
          // The selectable aggregates more content than its first paragraph
          // (a scroll view's container, for example), so the offsets cannot be
          // mapped onto a single block. Report the selected text itself.
          fullText = part.plainText;
        }
        final TextSelection selection = rangeFits
            ? TextSelection(baseOffset: range.startOffset, extentOffset: range.endOffset)
            : TextSelection(baseOffset: 0, extentOffset: part.plainText.length);
        callback(fullText, selection, null);
        reported = true;
      }
    }

    if (!reported) {
      callback(content.plainText, TextSelection(baseOffset: 0, extentOffset: content.plainText.length), null);
    }
  }

  /// The full plain text of [selectable], used to report a block's selection.
  ///
  /// A text block registers through the internal selection container [Text]
  /// builds, so the paragraph is found in its render subtree; a selectable that
  /// is itself a paragraph exposes its span directly.
  String _plainTextOf(Selectable selectable, String fallback) {
    final String? cached = _plainTextCache[selectable];
    if (cached != null) {
      return cached;
    }
    String resolved = fallback;
    if (selectable is RenderParagraph) {
      resolved = (selectable as RenderParagraph).text.toPlainText();
    } else if (selectable is State) {
      final RenderObject? root = (selectable as State).context.findRenderObject();
      RenderParagraph? paragraph;
      void visit(RenderObject object) {
        if (paragraph != null) {
          return;
        }
        if (object is RenderParagraph) {
          paragraph = object;
          return;
        }
        object.visitChildren(visit);
      }

      if (root != null) {
        visit(root);
      }
      if (paragraph != null) {
        resolved = paragraph!.text.toPlainText();
      }
    }
    _plainTextCache[selectable] = resolved;
    return resolved;
  }
}
