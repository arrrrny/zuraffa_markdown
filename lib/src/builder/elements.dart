part of '../builder.dart';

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
