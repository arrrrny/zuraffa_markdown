part of '../builder.dart';

mixin _CloseOps on _MarkdownBuilderBase {
  @override
  void visitElementAfter(md.Element element) {
    final String tag = element.tag;
    if (tag == _kBlankLineTag) {
      // Handled entirely by [visitElementBefore]; no block was pushed.
      return;
    }

    final bool isBlock = _isBlockTag(tag) || (builders.containsKey(tag) && builders[tag]!.isBlockElement());
    if (isBlock) {
      if (_enclosingCellInline() == null) {
        _addAnonymousBlockIfNeeded();
      }
      _blockTagStack.removeLast();

      final _BlockElement current = _blocks.removeLast();

      Widget defaultChild() {
        if (current.children.isNotEmpty) {
          final String? anchorId = _registerAnchor(tag, element);
          final Column column = Column(
            key: anchorId == null ? null : anchorKeys![anchorId],
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: fitContent ? CrossAxisAlignment.start : CrossAxisAlignment.stretch,
            children: current.children,
          );
          if (anchorId != null) {
            _anchorWidgets[anchorId] = column;
            _anchorTopBlocks[anchorId] = _blocks.length > 1 ? _blocks[1] : current;
          }
          return column;
        } else {
          return const SizedBox();
        }
      }

      Widget? builtChild;
      Widget buildDefaultChild() => builtChild ??= defaultChild();

      Widget child =
          builders[tag]?.visitElementAfterWithContextAndChild(
            delegate.context,
            element,
            styleSheet.styles[tag],
            _inlines.isNotEmpty ? _inlines.last.style : null,
            current.children.isEmpty ? null : buildDefaultChild(),
          ) ??
          buildDefaultChild();

      if (_isListTag(tag)) {
        assert(_listIndents.isNotEmpty);
        _listIndents.removeLast();
      } else if (tag == 'li') {
        if (_listIndents.isNotEmpty) {
          // Guard: md.Element.empty('li') has no children list (children == null);
          // the previous `element.children!` access threw a TypeError on it.
          // Keep the empty-text marker when the list exists; when it does not,
          // render a plain bullet with no content marker.
          final List<md.Node>? liChildren = element.children;
          if (liChildren != null && liChildren.isEmpty) {
            liChildren.add(md.Text(''));
          }
          final md.Node? el = (liChildren != null && liChildren.isNotEmpty) ? liChildren[0] : null;
          Widget bullet;
          if (el is md.Element && el.attributes['type'] == 'checkbox') {
            final bool val = el.attributes.containsKey('checked');
            bullet = _buildCheckbox(val);
          } else {
            bullet = _buildBullet(_listIndents.last);
          }
          final EdgeInsets bulletPad = styleSheet.listBulletPadding ?? EdgeInsets.zero;
          final double indent = (styleSheet.listIndent ?? 0) + bulletPad.left + bulletPad.right;
          child = Row(
            mainAxisSize: fitContent ? MainAxisSize.min : MainAxisSize.max,
            textBaseline: listItemCrossAxisAlignment == MarkdownListItemCrossAxisAlignment.start
                ? null
                : TextBaseline.alphabetic,
            crossAxisAlignment: listItemCrossAxisAlignment == MarkdownListItemCrossAxisAlignment.start
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.baseline,
            children: <Widget>[
              if (bulletBuilder != null || checkboxBuilder != null)
                // Caller-supplied markers are arbitrary widgets: several
                // ordinary ones (LayoutBuilder, scrollables) cannot answer
                // intrinsic queries, so they keep the fixed cell.
                SizedBox(width: indent, child: bullet)
              else
                ConstrainedBox(
                  constraints: BoxConstraints(minWidth: indent),
                  // A tight width keeps the marker's own text alignment inside the
                  // indent; IntrinsicWidth only lets the cell grow when the scaled
                  // marker is wider than the indent.
                  child: IntrinsicWidth(child: bullet),
                ),
              Flexible(fit: fitContent ? FlexFit.loose : FlexFit.tight, child: child),
            ],
          );
          // An ordered ordinal ("1.") is meaningful position information, so
          // it is merged into the item's own stop instead of being announced
          // as a separate element: one stop reads "1. first".
          if (_listIndents.last != 'ul') {
            child = MergeSemantics(child: child);
          }
        }
      } else if (tag == 'table') {
        if (_tableNeedsHorizontalScroll(_tableColumnWidth)) {
          child = _ScrollControllerBuilder(
            builder: (BuildContext context, ScrollController tableScrollController, Widget? child) {
              return Scrollbar(
                controller: tableScrollController,
                thumbVisibility: styleSheet.tableScrollbarThumbVisibility,
                child: SingleChildScrollView(
                  controller: tableScrollController,
                  scrollDirection: Axis.horizontal,
                  padding: styleSheet.tablePadding,
                  child: child,
                ),
              );
            },
            child: _buildTable(),
          );
        } else {
          child = _buildTable();
        }
      } else if (tag == 'blockquote') {
        _isInBlockquote = false;
        child = DecoratedBox(
          decoration: styleSheet.blockquoteDecoration ?? const BoxDecoration(),
          child: Padding(padding: styleSheet.blockquotePadding ?? EdgeInsets.zero, child: child),
        );
      } else if (tag == 'pre') {
        child = Container(clipBehavior: Clip.hardEdge, decoration: styleSheet.codeblockDecoration, child: child);
      } else if (tag == 'hr') {
        if (!builders.containsKey(tag)) {
          child = Container(decoration: styleSheet.horizontalRuleDecoration);
        }
      }

      if (tag == 'hr' && paddingBuilders.containsKey(tag)) {
        child = Padding(padding: paddingBuilders[tag]!.getPadding(), child: child);
      }

      if (_isListTag(tag)) {
        final EdgeInsets? listPadding = styleSheet.listPadding;
        if (listPadding != null && listPadding != EdgeInsets.zero) {
          child = Padding(padding: listPadding, child: child);
        }
      }

      final _InlineElement? cell = _enclosingCellInline();
      if (cell != null) {
        // A block nested inside a table cell is emitted INTO that cell, not
        // as a sibling block of the cell (issue #226).
        cell.children.add(child);
      } else {
        _addBlockChild(child, tag: tag);
      }
      _blockWidgets[current] = child;
    } else {
      // An unknown container element (the `div` behind `> [!NOTE]`) can reach
      // here with too few inlines to unwind: `.removeLast()` then threw
      // RangeError and `.last` would too. Nothing to close in that case (#21).
      if (_inlines.length < 2) {
        _addAnonymousBlockIfNeeded();
        if (_currentBlockTag == tag) {
          _currentBlockTag = null;
        }
        _lastVisitedTag = tag;
        return;
      }
      final _InlineElement current = _inlines.removeLast();
      final _InlineElement parent = _inlines.last;
      EdgeInsets padding = EdgeInsets.zero;

      if (paddingBuilders.containsKey(tag)) {
        padding = paddingBuilders[tag]!.getPadding();
      }

      if (builders.containsKey(tag)) {
        final Widget? child = builders[tag]!.visitElementAfterWithContext(
          delegate.context,
          element,
          styleSheet.styles[tag],
          parent.style,
        );
        if (child != null) {
          // The returned widget represents the entire element, so discard all
          // existing inline children — replacing only children[0] leaves any
          // siblings (e.g. link text split on a `_`/`*` delimiter) to leak
          // through to the parent and render twice. See issue #132.
          current.children
            ..clear()
            ..add(child);
        }
      } else if (tag == 'img') {
        // Guard: an img with no `src` attribute (md.Element.empty('img')) must
        // not throw; skip emitting an image widget when src is absent.
        final String? src = element.attributes['src'];
        if (src != null) {
          current.children.add(
            _buildPadding(
              padding,
              _buildImage(src, element.attributes['title'], element.attributes['alt'], parent.style),
            ),
          );
        }
      } else if (tag == 'br') {
        current.children.add(_buildRichText(const TextSpan(text: '\n')));
      } else if (tag == 'th' || tag == 'td') {
        final bool isHeaderCell = tag == 'th';
        TextAlign? align;
        final String? alignAttribute = element.attributes['align'];
        if (alignAttribute == null) {
          align = tag == 'th' ? styleSheet.tableHeadAlign : TextAlign.start;
        } else {
          switch (alignAttribute) {
            case 'left':
              align = TextAlign.left;
            case 'center':
              align = TextAlign.center;
            case 'right':
              align = TextAlign.right;
          }
        }
        final Widget child = _buildTableCell(
          _mergeInlineChildren(current.children, align),
          textAlign: align,
          isHeader: isHeaderCell,
        );
        _tables.last.rows.last.children.add(child);
      } else if (tag == 'a') {
        if (!builders.containsKey('a')) {
          _linkHandlers.removeLast();
          _linkDestinations.removeLast();
        }
        final Uri? destination = Uri.tryParse(element.attributes['href'] ?? '');
        if (videoBuilder != null && destination != null && _isVideoUri(destination)) {
          final String? text = extractTextFromElement(element);
          current.children
            ..clear()
            ..add(videoBuilder!(destination, element.attributes['title'], text == null || text.isEmpty ? null : text));
        }
      } else if (tag == 'sup') {
        // Guard: an empty sup as the first inline has no preceding child to
        // merge into; the previous `current.children.last` threw a StateError.
        if (current.children.isNotEmpty) {
          final Widget c = current.children.last;
          final InlineSpan? inlineSpan = _getInlineSpanFromText(c);
          final TextSpan? textSpan = inlineSpan is TextSpan ? inlineSpan : null;
          if (textSpan != null) {
            final Widget richText = _buildRichText(
              TextSpan(
                recognizer: textSpan.recognizer,
                text: element.textContent,
                style: textSpan.style?.copyWith(
                  fontFeatures: <FontFeature>[
                    const FontFeature.enable('sups'),
                    if (styleSheet.superscriptFontFeatureTag != null)
                      FontFeature.enable(styleSheet.superscriptFontFeatureTag!),
                  ],
                ),
              ),
            );
            current.children.removeLast();
            current.children.add(richText);
          }
        }
      }

      if (current.children.isNotEmpty) {
        parent.children.addAll(current.children);
      }
    }
    if (_currentBlockTag == tag) {
      _currentBlockTag = null;
    }
    _lastVisitedTag = tag;
  }
}
