part of '../builder.dart';

mixin _BuildOps on _MarkdownBuilderBase {
  /// Returns widgets that display the given Markdown nodes.
  ///
  /// The returned widgets are typically used as children in a [ListView].
  @override
  List<Widget> build(List<md.Node> nodes) {
    _listIndents.clear();
    _blocks.clear();
    _tables.clear();
    _inlines.clear();
    _linkHandlers.clear();
    _anchorIndices.clear();
    _anchorWidgets.clear();
    _anchorTopBlocks.clear();
    _blockWidgets.clear();
    _linkHrefs.clear();
    _usedAnchors.clear();
    _linkDestinations.clear();
    _blockTagStack.clear();
    _isInBlockquote = false;
    _blankLineHeight = null;

    builders.forEach((String key, MarkdownElementBuilder value) {
      if (value.isBlockElement()) {
        _kBlockTags.add(key);
      }
    });

    _blocks.add(_BlockElement(null));

    for (final md.Node node in nodes) {
      assert(_blocks.length == 1);
      node.accept(this);
    }

    _addAnonymousBlockIfNeeded();

    assert(_tables.isEmpty);
    assert(_inlines.isEmpty);
    assert(!_isInBlockquote);
    final List<Widget> children = _blocks.single.children;
    // A heading nested inside another block is not a direct child of the
    // returned list, so its index is resolved through the top-level block that
    // contains it.
    for (final MapEntry<String, Widget> anchor in _anchorWidgets.entries) {
      final _BlockElement? top = _anchorTopBlocks[anchor.key];
      final Widget? located = top == null ? anchor.value : _blockWidgets[top];
      final int index = located == null ? -1 : children.indexOf(located);
      if (index != -1) {
        _anchorIndices[anchor.key] = index;
      }
    }
    return children;
  }

  /// The position in [build]'s returned list of every heading anchor widget.
  ///
  /// Filled by [build]. A heading nested inside another block is mapped to the
  /// index of its top-level ancestor.
  @override
  Map<String, int> get anchorIndices => _anchorIndices;

  /// Registers a unique GitHub-style anchor id for a heading and returns it.
  ///
  /// Returns null when anchor registration is off or [tag] is not a heading.
  @override
  String? _registerAnchor(String tag, md.Element element) {
    final Map<String, GlobalKey>? keys = anchorKeys;
    if (keys == null || !_kHeadingTags.contains(tag)) {
      return null;
    }
    final String base = markdownAnchorId(element.textContent);
    final String stem = base.isEmpty ? 'section' : base;
    String id = stem;
    int suffix = 0;
    while (_usedAnchors.contains(id)) {
      suffix += 1;
      id = '$stem-$suffix';
    }
    _usedAnchors.add(id);
    keys.putIfAbsent(id, GlobalKey.new);
    return id;
  }

  @override
  bool visitElementBefore(md.Element element) {
    final String tag = element.tag;
    if (tag == _kBlankLineTag) {
      // A preserved blank line is exactly one line of empty space: no text to
      // render, copy or report to a selection callback. It sits before the
      // next block's own separator, so the extra line adds to that gap.
      _blocks.last.children.add(SizedBox(height: _lineHeight()));
      return false;
    }
    _currentBlockTag ??= tag;
    _lastVisitedTag = tag;

    if (builders.containsKey(tag)) {
      builders[tag]!.visitElementBefore(element);
    }

    if (paddingBuilders.containsKey(tag)) {
      paddingBuilders[tag]!.visitElementBefore(element);
    }

    int? start;
    final bool isBlock = _isBlockTag(tag) || (builders.containsKey(tag) && builders[tag]!.isBlockElement());
    if (isBlock) {
      _addAnonymousBlockIfNeeded();
      _blockTagStack.add(tag);
      if (_isListTag(tag)) {
        _listIndents.add(tag);
        final String? startAttr = element.attributes['start'];
        if (startAttr != null) {
          final int? parsed = int.tryParse(startAttr);
          if (parsed != null) {
            start = parsed - 1;
          }
        }
      } else if (tag == 'blockquote') {
        _isInBlockquote = true;
      } else if (tag == 'table') {
        _tables.add(_TableElement());
      } else if (tag == 'tr') {
        final int length = _tables.single.rows.length;
        Decoration? decoration = styleSheet.tableCellsDecoration;

        if (length == 0) {
          decoration = styleSheet.tableHeadCellsDecoration ?? styleSheet.tableCellsDecoration;
        } else if (length.isEven) {
          decoration = styleSheet.tableCellsDecoration;
        } else {
          decoration = null;
        }
        _tables.single.rows.add(_TableRow(decoration: decoration));
      }
      final _BlockElement bElement = _BlockElement(tag);
      if (start != null) {
        bElement.nextListIndex = start;
      }
      _blocks.add(bElement);
    } else {
      if (tag == 'a' && !builders.containsKey('a')) {
        final String? text = extractTextFromElement(element);
        // Don't add empty links
        if (text == null) {
          return false;
        }
        final String? destination = element.attributes['href'];
        final String title = element.attributes['title'] ?? '';

        final GestureRecognizer handler = delegate.createLink(text, destination, title);
        _linkHandlers.add(handler);
        _linkHrefs[handler] = destination;
        _linkDestinations.add(destination == null ? null : Uri.tryParse(destination));
      }

      _addParentInlineIfNeeded(_blocks.last.tag);

      // The Markdown parser passes empty table data tags for blank
      // table cells. Insert a text node with an empty string in this
      // case for the table cell to get properly created.
      if (element.tag == 'td' && element.children != null && element.children!.isEmpty) {
        element.children!.add(md.Text(''));
      }

      final TextStyle? parentStyle = _inlines.last.style;
      final TextStyle? tagStyle = styleSheet.styles[tag];
      _inlines.add(_InlineElement(tag, style: parentStyle != null ? parentStyle.merge(tagStyle) : tagStyle));
    }

    return true;
  }

  /// Returns the text, if any, from [element] and its descendants.
  @override
  String? extractTextFromElement(md.Node element) {
    return element is md.Element && (element.children?.isNotEmpty ?? false)
        ? element.children!.map((md.Node e) => e is md.Text ? e.text : extractTextFromElement(e)).join()
        : (element is md.Element && (element.attributes.isNotEmpty) ? element.attributes['alt'] : '');
  }

  @override
  void visitText(md.Text text) {
    // Don't allow text directly under the root.
    if (_blocks.last.tag == null) {
      return;
    }

    _addParentInlineIfNeeded(_blocks.last.tag);

    // Define trim text function to remove spaces from text elements in
    // accordance with Markdown specifications.
    String trimText(String text) {
      // The leading spaces pattern is used to identify spaces
      // at the beginning of a line of text.
      final RegExp leadingSpacesPattern = RegExp(r'^ *');

      // The soft line break is used to identify the spaces at the end of a line
      // of text and the leading spaces in the immediately following the line
      // of text. These spaces are removed in accordance with the Markdown
      // specification on soft line breaks.
      final RegExp softLineBreakPattern = RegExp(r' ?\n *');

      // Leading spaces following a hard line break are ignored.
      // https://github.github.com/gfm/#example-657
      // Leading spaces in paragraph or list item are ignored
      // https://github.github.com/gfm/#example-192
      // https://github.github.com/gfm/#example-236
      if (const <String>['ul', 'ol', 'li', 'p', 'br'].contains(_lastVisitedTag)) {
        text = text.replaceAll(leadingSpacesPattern, '');
      }

      if (softLineBreak) {
        return text;
      }
      // A soft line break renders as a line break. CommonMark allows either a
      // space or a line break here, and Flutter text is not HTML: a reader
      // expects the line they typed to stay a line.
      return text.replaceAll(softLineBreakPattern, '\n');
    }

    Widget? child;
    if (_blocks.isNotEmpty && builders.containsKey(_blocks.last.tag)) {
      child = builders[_blocks.last.tag!]!.visitText(text, styleSheet.styles[_blocks.last.tag!]);
    } else if (_blocks.last.tag == 'pre') {
      child = _ScrollControllerBuilder(
        builder: (BuildContext context, ScrollController preScrollController, Widget? child) {
          return Scrollbar(
            controller: preScrollController,
            child: SingleChildScrollView(
              controller: preScrollController,
              scrollDirection: Axis.horizontal,
              padding: styleSheet.codeblockPadding,
              child: child,
            ),
          );
        },
        child: _buildRichText(delegate.formatText(styleSheet, text.text)),
      );
    } else {
      child = _buildRichText(
        TextSpan(
          style: _inlines.last.style,
          text: trimText(text.text),
          recognizer: _linkHandlers.isNotEmpty ? _linkHandlers.last : null,
          mouseCursor: _linkHandlers.isNotEmpty ? SystemMouseCursors.click : null,
        ),
        textAlign: _textAlignForBlockTag(_currentBlockTag),
      );
    }
    if (child != null) {
      _inlines.last.children.add(child);
    }

    _lastVisitedTag = null;
  }
}
