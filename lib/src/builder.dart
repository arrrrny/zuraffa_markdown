// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:markdown/markdown.dart' as md;

import '_functions_io.dart' if (dart.library.js_interop) '_functions_web.dart';
import 'anchor.dart';
import 'style_sheet.dart';
import 'widget.dart';

final List<String> _kBlockTags = <String>[
  'p',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'li',
  'blockquote',
  'pre',
  'ol',
  'ul',
  'hr',
  'table',
  'thead',
  'tbody',
  'tr',
  'section',
];

const List<String> _kListTags = <String>['ul', 'ol'];

/// Element [_BlankLineSyntax] produces for a preserved extra blank line.
///
/// The builder never renders it as a block: it adds exactly one line of empty
/// space at the element's position, before the next block's separator.
const String _kBlankLineTag = 'blankline';

bool _isBlockTag(String? tag) => _kBlockTags.contains(tag);

bool _isListTag(String tag) => _kListTags.contains(tag);

class _BlockElement {
  _BlockElement(this.tag);

  final String? tag;
  final List<Widget> children = <Widget>[];
  String? lastChildTag;

  int nextListIndex = 0;
}

class _TableElement {
  final List<_TableRow> rows = <_TableRow>[];
}

/// One table row under construction.
///
/// [TableRow] is `@immutable`, so its children are collected here while the
/// cells are built and the row is materialized once the table is complete.
class _TableRow {
  _TableRow({this.decoration});

  final Decoration? decoration;
  final List<Widget> children = <Widget>[];
}

/// A collection of widgets that should be placed adjacent to (inline with)
/// other inline elements in the same parent block.
///
/// Inline elements can be textual (a/em/strong) represented by [Text.rich]
/// widgets or images (img) represented by [Image.network] widgets.
///
/// Inline elements can be nested within other inline elements, inheriting their
/// parent's style along with the style of the block they are in.
///
/// When laying out inline widgets, first, any adjacent Text.rich widgets are
/// merged, then, all inline widgets are enclosed in a parent [Wrap] widget.
class _InlineElement {
  _InlineElement(this.tag, {this.style});

  final String? tag;

  /// Created by merging the style defined for this element's [tag] in the
  /// delegate's [MarkdownStyleSheet] with the style of its parent.
  final TextStyle? style;

  final List<Widget> children = <Widget>[];
}

/// A delegate used by [MarkdownBuilder] to control the widgets it creates.
abstract class MarkdownBuilderDelegate {
  /// Returns the [BuildContext] of the [MarkdownWidget].
  ///
  /// The context will be passed down to the
  /// [MarkdownElementBuilder.visitElementBefore] method and allows elements to
  /// get information from the context.
  BuildContext get context;

  /// Returns a gesture recognizer to use for an `a` element with the given
  /// text, `href` attribute, and title.
  GestureRecognizer createLink(String text, String? href, String title);

  /// Returns formatted text to use to display the given contents of a `pre`
  /// element.
  ///
  /// The `styleSheet` is the value of [MarkdownBuilder.styleSheet].
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code);
}

/// Builds a [Widget] tree from parsed Markdown.
///
/// See also:
///
///  * [Markdown], which is a widget that parses and displays Markdown.
class MarkdownBuilder implements md.NodeVisitor {
  /// Creates an object that builds a [Widget] tree from parsed Markdown.
  MarkdownBuilder({
    required this.delegate,
    required this.selectable,
    required this.styleSheet,
    required this.imageDirectory,
    required this.imageBuilder,
    this.imageErrorBuilder,
    this.videoBuilder,
    required this.checkboxBuilder,
    required this.bulletBuilder,
    required this.builders,
    required this.paddingBuilders,
    required this.listItemCrossAxisAlignment,
    this.fitContent = false,
    this.onSelectionChanged,
    this.onTapText,
    this.forceStrutHeight = true,
    this.contextMenuBuilder,
    this.selectionControls,
    this.selectionArea = false,
    this.softLineBreak = false,
    this.hasLinkTapHandler = false,
    this.isTappableLink,
    this.anchorKeys,
    this.maxLines,
    this.overflow,
  });

  /// A delegate that controls how link and `pre` elements behave.
  final MarkdownBuilderDelegate delegate;

  /// If true, the text is selectable.
  ///
  /// Defaults to false.
  final bool selectable;

  /// Whether the owning widget handles link taps (`onTapLink`).
  ///
  /// Only an interactive link needs a minimum tap target; when this is false
  /// the rendered text keeps its natural, compact layout.
  final bool hasLinkTapHandler;

  /// Whether a link with this destination is tappable even when
  /// [hasLinkTapHandler] is false (for example an in-page anchor link that the
  /// widget handles itself).
  ///
  /// Consulted per link run, so only the links that really respond get the
  /// minimum tap target instead of every block containing a link.
  final bool Function(String? href)? isTappableLink;

  /// Optional registry that receives a [GlobalKey] for every heading anchor.
  ///
  /// The key is attached to the heading's block widget so the owning
  /// [MarkdownWidget] can scroll a tapped `#fragment` link into view. Keys are
  /// added with [Map.putIfAbsent], so the caller owns their lifetime.
  final Map<String, GlobalKey>? anchorKeys;

  /// Defines which [TextStyle] objects to use for each type of element.
  final MarkdownStyleSheet styleSheet;

  /// The base directory holding images referenced by Img tags with local or network file paths.
  final String? imageDirectory;

  /// Call when build an image widget.
  final MarkdownImageBuilder? imageBuilder;

  /// Call when an image fails to load or decode.
  final ImageErrorWidgetBuilder? imageErrorBuilder;

  /// Call when building a video widget.
  ///
  /// A video is a link (`a`) or image (`img`) whose target ends with a video
  /// file extension. The package ships no video player, so a custom builder is
  /// the only way a video is rendered as anything other than its link text or
  /// image source.
  final MarkdownVideoBuilder? videoBuilder;

  /// Call when build a checkbox widget.
  final MarkdownCheckboxBuilder? checkboxBuilder;

  /// Called when building a custom bullet.
  final MarkdownBulletBuilder? bulletBuilder;

  /// Call when build a custom widget.
  final Map<String, MarkdownElementBuilder> builders;

  /// Call when build a padding for widget.
  final Map<String, MarkdownPaddingBuilder> paddingBuilders;

  /// Whether to allow the widget to fit the child content.
  final bool fitContent;

  /// Controls the cross axis alignment for the bullet and list item content
  /// in lists.
  ///
  /// Defaults to [MarkdownListItemCrossAxisAlignment.baseline], which
  /// does not allow for intrinsic height measurements.
  final MarkdownListItemCrossAxisAlignment listItemCrossAxisAlignment;

  /// Called when the user changes selection when [selectable] is set to true.
  final MarkdownOnSelectionChangedCallback? onSelectionChanged;

  /// Default tap handler used when [selectable] is set to true
  final VoidCallback? onTapText;

  /// Whether the strut height is forced onto every line of a text block.
  ///
  /// Defaults to true, which keeps a consistent line height within each block
  /// so mixed font weights no longer shift it. Set to false to let lines grow
  /// to their natural height; the [StrutStyle] is still applied as a minimum.
  ///
  /// The strut is never forced for a block containing a [WidgetSpan], which
  /// may be taller than the strut and must be able to expand its line.
  final bool forceStrutHeight;

  /// Builds the text selection toolbar when [selectable] is set to true.
  ///
  /// Set this to null to suppress the text selection context menu.
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  /// The controls used to build the selection handles and the selection
  /// toolbar for selectable content.
  ///
  /// When null, the per-block [SelectableText] keeps its platform-adaptive
  /// controls.
  final TextSelectionControls? selectionControls;

  /// Whether [selectable] content is rendered for a single selection surface
  /// (a [SelectableRegion]) instead of one [SelectableText] per block.
  ///
  /// When true, blocks are plain text so a selection can span block
  /// boundaries; [onTapText] is wired through a gesture detector because
  /// there is no per-block [SelectableText] to carry the tap handler.
  ///
  /// Defaults to false.
  final bool selectionArea;

  /// Whether to keep the spaces at the end of a line and at the start of the
  /// next line around a soft line break.
  ///
  /// When false (the default) those spaces are removed, as the Markdown
  /// specification requires. The line break itself is always kept: soft line
  /// breaks render as line breaks (CommonMark allows either a space or a line
  /// break, and a Flutter reader expects the line they typed).
  final bool softLineBreak;

  /// The maximum number of lines each text block may occupy.
  ///
  /// Defaults to null, which lays out every line.
  final int? maxLines;

  /// How a text block that exceeds [maxLines] is painted.
  ///
  /// Defaults to null, which keeps the inherited [DefaultTextStyle.overflow].
  final TextOverflow? overflow;

  final List<String> _listIndents = <String>[];
  final List<_BlockElement> _blocks = <_BlockElement>[];
  final List<_TableElement> _tables = <_TableElement>[];
  final List<_InlineElement> _inlines = <_InlineElement>[];
  final List<GestureRecognizer> _linkHandlers = <GestureRecognizer>[];
  final Map<String, int> _anchorIndices = <String, int>{};
  final Map<String, Widget> _anchorWidgets = <String, Widget>{};
  // The top-level block that ultimately carries each anchor widget. A heading
  // nested in a blockquote or list item is not a direct child of the returned
  // list, so its index is found through this ancestor.
  final Map<String, _BlockElement> _anchorTopBlocks = <String, _BlockElement>{};
  // The widget each closed block contributed to its parent, used to locate a
  // top-level block in the returned children by identity.
  final Map<_BlockElement, Widget> _blockWidgets = <_BlockElement, Widget>{};
  // The destination of each link recognizer, so a link run can be judged
  // tappable per href.
  final Map<GestureRecognizer, String?> _linkHrefs = <GestureRecognizer, String?>{};
  final Set<String> _usedAnchors = <String>{};

  /// Destinations of the enclosing links, parallel to [_linkHandlers].
  final List<Uri?> _linkDestinations = <Uri?>[];
  String? _currentBlockTag;
  final List<String> _blockTagStack = <String>[];
  String? _lastVisitedTag;
  bool _isInBlockquote = false;
  double? _blankLineHeight;

  /// Returns widgets that display the given Markdown nodes.
  ///
  /// The returned widgets are typically used as children in a [ListView].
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
  Map<String, int> get anchorIndices => _anchorIndices;

  static const List<String> _kHeadingTags = <String>['h1', 'h2', 'h3', 'h4', 'h5', 'h6'];

  /// Registers a unique GitHub-style anchor id for a heading and returns it.
  ///
  /// Returns null when anchor registration is off or [tag] is not a heading.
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
        if (element.attributes['start'] != null) {
          start = int.parse(element.attributes['start']!) - 1;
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

  @override
  void visitElementAfter(md.Element element) {
    final String tag = element.tag;
    if (tag == _kBlankLineTag) {
      // Handled entirely by [visitElementBefore]; no block was pushed.
      return;
    }

    final bool isBlock = _isBlockTag(tag) || (builders.containsKey(tag) && builders[tag]!.isBlockElement());
    if (isBlock) {
      _addAnonymousBlockIfNeeded();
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
          if (element.children!.isEmpty) {
            element.children!.add(md.Text(''));
          }
          Widget bullet;
          final md.Node el = element.children![0];
          if (el is md.Element && el.attributes['type'] == 'checkbox') {
            final bool val = el.attributes.containsKey('checked');
            bullet = _buildCheckbox(val);
          } else {
            bullet = _buildBullet(_listIndents.last);
          }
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
                SizedBox(
                  width:
                      styleSheet.listIndent! + styleSheet.listBulletPadding!.left + styleSheet.listBulletPadding!.right,
                  child: bullet,
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth:
                        styleSheet.listIndent! +
                        styleSheet.listBulletPadding!.left +
                        styleSheet.listBulletPadding!.right,
                  ),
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
          decoration: styleSheet.blockquoteDecoration!,
          child: Padding(padding: styleSheet.blockquotePadding!, child: child),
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

      _addBlockChild(child, tag: tag);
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
        // create an image widget for this image
        current.children.add(
          _buildPadding(
            padding,
            _buildImage(
              element.attributes['src']!,
              element.attributes['title'],
              element.attributes['alt'],
              parent.style,
            ),
          ),
        );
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
        _tables.single.rows.last.children.add(child);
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

      if (current.children.isNotEmpty) {
        parent.children.addAll(current.children);
      }
    }
    if (_currentBlockTag == tag) {
      _currentBlockTag = null;
    }
    _lastVisitedTag = tag;
  }

  /// The column width used for every table cell.
  ///
  /// This is [MarkdownStyleSheet.tableColumnWidth], capped at
  /// [MarkdownStyleSheet.tableMaxColumnWidth] when that is set. A flexible
  /// column width already shares the viewport, so it is never capped.
  TableColumnWidth get _tableColumnWidth {
    final TableColumnWidth columnWidth = styleSheet.tableColumnWidth!;
    final double? maxColumnWidth = styleSheet.tableMaxColumnWidth;
    if (maxColumnWidth == null || columnWidth is FlexColumnWidth || columnWidth is FractionColumnWidth) {
      return columnWidth;
    }
    return MinColumnWidth(columnWidth, FixedColumnWidth(maxColumnWidth));
  }

  /// Whether a table using [columnWidth] must scroll horizontally.
  ///
  /// Content-sized columns can grow past the viewport. A composite width
  /// scrolls only when every part is content-sized: a width with any flex
  /// part shares the viewport instead.
  static bool _tableNeedsHorizontalScroll(TableColumnWidth columnWidth) {
    if (columnWidth is FixedColumnWidth || columnWidth is IntrinsicColumnWidth) {
      return true;
    }
    if (columnWidth is MinColumnWidth) {
      return _tableNeedsHorizontalScroll(columnWidth.a) && _tableNeedsHorizontalScroll(columnWidth.b);
    }
    if (columnWidth is MaxColumnWidth) {
      return _tableNeedsHorizontalScroll(columnWidth.a) && _tableNeedsHorizontalScroll(columnWidth.b);
    }
    return false;
  }

  Widget _buildTable() {
    final Table table = Table(
      defaultColumnWidth: _tableColumnWidth,
      defaultVerticalAlignment: styleSheet.tableVerticalAlignment,
      border: styleSheet.tableBorder,
      children: <TableRow>[
        for (final _TableRow row in _tables.removeLast().rows)
          TableRow(decoration: row.decoration, children: row.children),
      ],
    );

    // Clip the table to the border radius if one is specified
    final BorderRadiusGeometry? borderRadius = styleSheet.tableBorder?.borderRadius;
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius, child: table);
    }

    return table;
  }

  /// Video file extensions recognized by [_isVideoUri].
  ///
  /// A link or image whose target ends with one of these extensions is handed
  /// to the `videoBuilder` hook. This is the single list the widget
  /// documentation refers to.
  static const Set<String> videoExtensions = <String>{'mp4', 'm4v', 'mov', 'webm', 'ogv'};

  /// Whether [uri] points at a video file, judged by its path extension.
  static bool _isVideoUri(Uri uri) {
    final String path = uri.path.toLowerCase();
    final int dot = path.lastIndexOf('.');
    return dot >= 0 && videoExtensions.contains(path.substring(dot + 1));
  }

  Widget _buildImage(String src, String? title, String? alt, TextStyle? style) {
    final List<String> parts = src.split('#');
    if (parts.isEmpty) {
      return const SizedBox();
    }

    final String path = parts.first;
    double? width;
    double? height;
    if (parts.length == 2) {
      final List<String> dimensions = parts.last.split('x');
      if (dimensions.length == 2) {
        width = double.tryParse(dimensions[0]);
        height = double.tryParse(dimensions[1]);
      }
    }

    final Uri? uri = Uri.tryParse(path);
    // `#…` is a size hint for images, but a media fragment for video
    // (`#t=10`), so the video path sees the untouched source.
    final Uri? videoUri = Uri.tryParse(src);

    if (uri == null) {
      return const SizedBox();
    }

    // A video link builds its own video widget after this image, so building
    // one here too would discard the first widget (and leak any player it
    // allocated).
    final Uri? linkDestination = _linkDestinations.isEmpty ? null : _linkDestinations.last;
    final bool enclosingLinkIsVideo = videoBuilder != null && linkDestination != null && _isVideoUri(linkDestination);

    Widget child;
    if (videoBuilder != null && !enclosingLinkIsVideo && videoUri != null && _isVideoUri(videoUri)) {
      child = videoBuilder!(videoUri, title, alt);
    } else if (imageBuilder != null) {
      child = imageBuilder!(uri, title, alt);
    } else {
      // A source that turns out not to be an image (an SVG document, an HTML
      // page, a 404) must not vanish silently. The alt text is the textual
      // alternative the author gave for it, so render that instead of an
      // invisible box when the image cannot be decoded (issue #52).
      final String? altText = alt != null && alt.isNotEmpty ? alt : null;
      // An explicit error builder wins over the alt-text fallback: the caller
      // asked for its own error widget (issue #16).
      final ImageErrorWidgetBuilder? errorBuilder =
          imageErrorBuilder ??
          (altText == null
              ? null
              : (BuildContext context, Object error, StackTrace? stackTrace) =>
                    _buildRichText(TextSpan(text: altText, style: style)));
      child = kDefaultImageBuilder(uri, imageDirectory, width, height, errorBuilder: errorBuilder);
    }

    if (_linkHandlers.isNotEmpty) {
      final TapGestureRecognizer recognizer = _linkHandlers.last as TapGestureRecognizer;
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: recognizer.onTap, child: child),
      );
    } else {
      return child;
    }
  }

  Widget _buildCheckbox(bool checked) {
    if (checkboxBuilder != null) {
      return checkboxBuilder!(checked);
    }
    return Padding(
      padding: styleSheet.listBulletPadding!,
      child: Icon(
        checked ? Icons.check_box : Icons.check_box_outline_blank,
        size: styleSheet.checkbox!.fontSize,
        color: styleSheet.checkbox!.color,
      ),
    );
  }

  Widget _buildBullet(String listTag) {
    final int index = _blocks.last.nextListIndex;
    final bool isUnordered = listTag == 'ul';

    if (bulletBuilder != null) {
      return Padding(
        padding: styleSheet.listBulletPadding!,
        child: bulletBuilder!(
          MarkdownBulletParameters(
            index: index,
            style: isUnordered ? BulletStyle.unorderedList : BulletStyle.orderedList,
            nestLevel: _listIndents.length - 1,
          ),
        ),
      );
    }

    // The unordered bullet is decorative: a screen reader already conveys the
    // list structure, and announcing it as its own element ("bullet") both
    // adds noise and steals the announcement from the item's text. An ordered
    // ordinal is meaningful position information, so it stays in the
    // semantics tree and is merged into the item's stop (see the `li` Row).
    if (isUnordered) {
      return Padding(
        padding: styleSheet.listBulletPadding!,
        child: ExcludeSemantics(
          child: Text('•', textAlign: styleSheet.listBulletTextAlign ?? TextAlign.center, style: styleSheet.listBullet),
        ),
      );
    }

    return Padding(
      padding: styleSheet.listBulletPadding!,
      child: Text(
        '${index + 1}.',
        textAlign: styleSheet.listBulletTextAlign ?? TextAlign.right,
        style: styleSheet.listBullet,
      ),
    );
  }

  /// The [WrapAlignment] that packs a cell's content on the same physical side
  /// as its [TextAlign].
  ///
  /// [TextAlign.start] and [TextAlign.end] are direction-relative and map
  /// straight through. [TextAlign.left] and [TextAlign.right] come from an
  /// explicit `align` attribute, which is physical, so under RTL they must be
  /// mirrored.
  WrapAlignment _wrapAlignmentForTextAlign(TextAlign? textAlign) {
    final bool rtl = Directionality.maybeOf(delegate.context) == TextDirection.rtl;
    switch (textAlign) {
      case TextAlign.center:
        return WrapAlignment.center;
      case TextAlign.left:
        return rtl ? WrapAlignment.end : WrapAlignment.start;
      case TextAlign.right:
        return rtl ? WrapAlignment.start : WrapAlignment.end;
      case TextAlign.end:
        return WrapAlignment.end;
      case TextAlign.start:
      default:
        return WrapAlignment.start;
    }
  }

  Widget _buildTableCell(List<Widget?> children, {TextAlign? textAlign, bool isHeader = false}) {
    final EdgeInsets cellPadding = isHeader && styleSheet.tableHeadCellsPadding != null
        ? styleSheet.tableHeadCellsPadding!
        : styleSheet.tableCellsPadding!;

    final TextStyle cellStyle = isHeader && styleSheet.tableHead != null
        ? styleSheet.tableHead!
        : styleSheet.tableBody!;

    return TableCell(
      child: Padding(
        padding: cellPadding,
        child: DefaultTextStyle(
          style: cellStyle,
          textAlign: textAlign,
          child: Wrap(alignment: _wrapAlignmentForTextAlign(textAlign), children: children as List<Widget>),
        ),
      ),
    );
  }

  Widget _buildPadding(EdgeInsets padding, Widget child) {
    if (padding == EdgeInsets.zero) {
      return child;
    }

    return Padding(padding: padding, child: child);
  }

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
  double _lineHeight() {
    return _blankLineHeight ??= () {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: ' ', style: styleSheet.p),
        textDirection: Directionality.maybeOf(delegate.context) ?? TextDirection.ltr,
        textScaler: MediaQuery.maybeTextScalerOf(delegate.context) ?? TextScaler.noScaling,
      )..layout();
      final double height = painter.height;
      painter.dispose();
      return height;
    }();
  }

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

    // Merge the style of the parent with the style of the children
    final Iterable<InlineSpan> spans = span.children!.map((InlineSpan childSpan) {
      if (childSpan is TextSpan) {
        return TextSpan(
          text: childSpan.text,
          recognizer: childSpan.recognizer,
          semanticsLabel: childSpan.semanticsLabel,
          style: childSpan.style?.merge(span.style),
        );
      } else {
        return childSpan;
      }
    });

    return spans;
  }

  // Accesses the TextSpan property correctly depending on the widget type.
  // Returns null if not a valid (text) widget.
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
        return styleSheet.pPadding!;
      case 'h1':
        return styleSheet.h1Padding!;
      case 'h2':
        return styleSheet.h2Padding!;
      case 'h3':
        return styleSheet.h3Padding!;
      case 'h4':
        return styleSheet.h4Padding!;
      case 'h5':
        return styleSheet.h5Padding!;
      case 'h6':
        return styleSheet.h6Padding!;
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
          nextChild.style == previous.style;

      if (matchStyle) {
        mergedSpans.add(
          TextSpan(
            text: previous.toPlainText() + nextChild.toPlainText(),
            recognizer: previous.recognizer,
            semanticsLabel: previous.semanticsLabel,
            style: previous.style,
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

  Widget _buildRichText(TextSpan text, {TextAlign? textAlign, String? key}) {
    //Adding a unique key prevents the problem of using the same link handler for text spans with the same text
    final Key k = key == null ? UniqueKey() : Key(key);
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
