part of '../builder.dart';

abstract class _MarkdownBuilderBase implements md.NodeVisitor {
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

  /// Initializes the public final fields.
  _MarkdownBuilderBase({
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

  /// Whether [tag] is a block element: one of the built-in block tags, or a
  /// registered custom builder that reports [MarkdownElementBuilder.isBlockElement].
  ///
  /// Resolved per build against this builder's own [builders], so registering
  /// a custom block builder never mutates shared state (issue #187).
  bool _isBlockTag(String? tag) =>
      tag != null && (_kBlockTags.contains(tag) || (builders[tag]?.isBlockElement() ?? false));

  /// The innermost open table-cell frame (`td`/`th`) on the inline stack, or
  /// null when not inside a cell.
  ///
  /// A block that opens inside a cell must be emitted INTO that cell rather
  /// than flushed into the enclosing block as a sibling: flushing clears the
  /// cell frame, and the cell then never closes into its row (issue #226).
  _InlineElement? _enclosingCellInline() {
    for (int i = _inlines.length - 1; i >= 0; i--) {
      final String? tag = _inlines[i].tag;
      if (tag == 'td' || tag == 'th') {
        return _inlines[i];
      }
    }
    return null;
  }

  // Abstract member signatures; the mixins provide the implementations.
  List<Widget> build(List<md.Node> nodes);
  Map<String, int> get anchorIndices;
  String? _registerAnchor(String tag, md.Element element);
  @override
  bool visitElementBefore(md.Element element);
  String? extractTextFromElement(md.Node element);
  @override
  void visitText(md.Text text);
  @override
  void visitElementAfter(md.Element element);
  TableColumnWidth get _tableColumnWidth;
  Widget _buildTable();
  Widget _buildImage(String src, String? title, String? alt, TextStyle? style);
  Widget _buildCheckbox(bool checked);
  Widget _buildBullet(String listTag);
  Widget _buildTableCell(List<Widget?> children, {TextAlign? textAlign, bool isHeader = false});
  Widget _buildPadding(EdgeInsets padding, Widget child);
  void _addParentInlineIfNeeded(String? tag);
  void _addBlockChild(Widget child, {String? tag});
  double _lineHeight();
  void _addAnonymousBlockIfNeeded();
  InlineSpan? _getInlineSpanFromText(Widget widget);
  List<Widget> _mergeInlineChildren(List<Widget> children, TextAlign? textAlign);
  TextAlign _textAlignForBlockTag(String? blockTag);
  Widget _buildRichText(TextSpan text, {TextAlign? textAlign});
}
