part of '../widget.dart';

/// A base class for widgets that parse and display Markdown.
///
/// Supports all standard Markdown from the original
/// [Markdown specification](https://github.github.com/gfm/).
///
/// See also:
///
///  * [Markdown], which is a scrolling container of Markdown.
///  * [MarkdownBody], which is a non-scrolling container of Markdown.
///  * <https://github.github.com/gfm/>
abstract class MarkdownWidget extends StatefulWidget {
  /// Creates a widget that parses and displays Markdown.
  ///
  /// The [data] argument must not be null.
  const MarkdownWidget({
    super.key,
    required this.data,
    this.selectable = false,
    this.styleSheet,
    this.styleSheetTheme = MarkdownStyleSheetBaseTheme.material,
    this.syntaxHighlighter,
    this.onSelectionChanged,
    this.onTapLink,
    this.onTapText,
    this.forceStrutHeight = true,
    this.contextMenuBuilder = _defaultContextMenuBuilder,
    this.selectionControls,
    this.imageDirectory,
    this.blockSyntaxes,
    this.inlineSyntaxes,
    this.extensionSet,
    this.imageBuilder,
    this.imageErrorBuilder,
    this.videoBuilder,
    this.checkboxBuilder,
    this.bulletBuilder,
    this.builders = const <String, MarkdownElementBuilder>{},
    this.paddingBuilders = const <String, MarkdownPaddingBuilder>{},
    this.fitContent = false,
    this.listItemCrossAxisAlignment = MarkdownListItemCrossAxisAlignment.baseline,
    this.softLineBreak = false,
    this.joinSelectedBlocks = false,
    this.relaxedEmphasis = false,
    this.anchorLinks = true,
    this.maxLines,
    this.overflow,
  });

  /// The Markdown to display.
  final String data;

  /// If true, the text is selectable.
  ///
  /// Selection runs over the whole document rather than one block at a time:
  /// the content is wrapped in a single selection surface so a drag can span
  /// paragraphs, and copying a multi-block selection keeps the block
  /// separators. The per-block [onSelectionChanged] callback still reports
  /// each block's own text and selection.
  ///
  /// Inside an ancestor selection surface (for example a [SelectionArea]
  /// wrapping this widget), no second surface is created: the Markdown joins
  /// the ancestor's selection instead, so a drag can cross its boundary and
  /// the ancestor's `onSelectionChanged` reports the Markdown text too. In
  /// that case [onSelectionChanged] is not called; listen on the ancestor
  /// instead.
  ///
  /// A custom [contextMenuBuilder] keeps the legacy per-block
  /// [SelectableText] implementation, since an editable-text toolbar cannot be
  /// hosted by the shared selection surface. When an ancestor selection
  /// surface owns selection, its toolbar is used instead and
  /// [contextMenuBuilder] is ignored.
  ///
  /// Defaults to false.
  final bool selectable;

  /// The styles to use when displaying the Markdown.
  ///
  /// If null, the styles are inferred from the current [Theme].
  final MarkdownStyleSheet? styleSheet;

  /// Setting to specify base theme for MarkdownStyleSheet
  ///
  /// Default to [MarkdownStyleSheetBaseTheme.material]
  final MarkdownStyleSheetBaseTheme? styleSheetTheme;

  /// The syntax highlighter used to color text in `pre` elements.
  ///
  /// It is called once per fenced or indented code block with that block's
  /// text; inline `code` spans are not passed to it. See
  /// `PatternSyntaxHighlighter` for a rule-based implementation.
  ///
  /// If null, the [MarkdownStyleSheet.code] style is used for `pre` elements.
  final SyntaxHighlighter? syntaxHighlighter;

  /// Called when the user taps a link.
  final MarkdownTapLinkCallback? onTapLink;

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
  ///
  /// Changing this re-parses the Markdown.
  final bool forceStrutHeight;

  /// Builds the text selection toolbar when [selectable] is set to true.
  ///
  /// Defaults to the platform-adaptive Flutter text selection toolbar. Set this
  /// to null to suppress the text selection context menu.
  ///
  /// A custom builder keeps the per-block [SelectableText] implementation,
  /// because an editable-text toolbar cannot be hosted by the shared selection
  /// surface that cross-block selection uses. When an ancestor selection
  /// surface owns selection, that surface's toolbar is used and this builder is
  /// ignored.
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  /// The controls used to build the selection handles and the selection
  /// toolbar for selectable content.
  ///
  /// When null (the default), the platform-adaptive controls are used:
  /// Material handles on Android and Fuchsia, desktop handles on Linux and
  /// Windows, and Cupertino handles on iOS and macOS. Pass a custom
  /// [TextSelectionControls] to override the handles, for example
  /// [materialTextSelectionHandleControls] to force Material handles on every
  /// platform.
  ///
  /// Only takes effect when [selectable] is true. It applies to both selection
  /// implementations: the shared selection surface and the per-block
  /// [SelectableText] used with a custom [contextMenuBuilder].
  final TextSelectionControls? selectionControls;

  /// Builds the platform-adaptive selection toolbar for whichever Material
  /// family this tree actually uses.
  ///
  /// [material_ui]'s [AdaptiveTextSelectionToolbar] insists on [material_ui]'s
  /// own [MaterialLocalizations], which an SDK `MaterialApp` does not provide —
  /// building it there throws `No MaterialLocalizations found`. The ancestor
  /// `Theme` widget is the discriminator, the same test
  /// [_materialStyleSheet] uses.
  static Widget _defaultContextMenuBuilder(BuildContext context, EditableTextState editableTextState) {
    if (context.findAncestorWidgetOfExactType<sdk_material.Theme>() != null) {
      return sdk_material.AdaptiveTextSelectionToolbar.editableText(editableTextState: editableTextState);
    }
    return AdaptiveTextSelectionToolbar.editableText(editableTextState: editableTextState);
  }

  /// The base directory holding images referenced by Img tags with local or network file paths.
  final String? imageDirectory;

  /// Collection of custom block syntax types to be used parsing the Markdown data.
  ///
  /// Changing this re-parses the Markdown.
  final List<md.BlockSyntax>? blockSyntaxes;

  /// Collection of custom inline syntax types to be used parsing the Markdown data.
  ///
  /// Changing this re-parses the Markdown.
  final List<md.InlineSyntax>? inlineSyntaxes;

  /// Markdown syntax extension set
  ///
  /// Defaults to [md.ExtensionSet.gitHubFlavored]
  ///
  /// Changing this re-parses the Markdown.
  final md.ExtensionSet? extensionSet;

  /// Call when build an image widget.
  final MarkdownImageBuilder? imageBuilder;

  /// Call when an image fails to load or decode.
  ///
  /// When provided, it is used instead of the default error widget (which
  /// renders the image's alt text, or an empty box when there is none). It
  /// only applies when [imageBuilder] is null, since a custom [imageBuilder]
  /// owns its own error handling.
  final ImageErrorWidgetBuilder? imageErrorBuilder;

  /// Call when building a video widget.
  ///
  /// A video is a link (`a`) or image (`img`) whose target ends with one of
  /// the extensions in [MarkdownBuilder.videoExtensions]. The package
  /// ships no video player; provide one here (for example backed by
  /// `video_player`). When this is null such elements render as usual: a link
  /// stays a link, and an image source is handed to [imageBuilder] or the
  /// default image builder.
  ///
  /// `alt` is the image's alt text for `img` elements, and the link text for
  /// `a` elements.
  final MarkdownVideoBuilder? videoBuilder;

  /// Call when build a checkbox widget.
  final MarkdownCheckboxBuilder? checkboxBuilder;

  /// Called when building a bullet
  final MarkdownBulletBuilder? bulletBuilder;

  /// Render certain tags, usually used with [extensionSet]
  ///
  /// For example, we will add support for `sub` tag:
  ///
  /// ```dart
  /// builders: {
  ///   'sub': SubscriptBuilder(),
  /// }
  /// ```
  ///
  /// The `SubscriptBuilder` is a subclass of [MarkdownElementBuilder].
  final Map<String, MarkdownElementBuilder> builders;

  /// Add padding for different tags (use only for block elements and img)
  ///
  /// For example, we will add padding for `img` tag:
  ///
  /// ```dart
  /// paddingBuilders: {
  ///   'img': ImgPaddingBuilder(),
  /// }
  /// ```
  ///
  /// The `ImgPaddingBuilder` is a subclass of [MarkdownPaddingBuilder].
  final Map<String, MarkdownPaddingBuilder> paddingBuilders;

  /// Whether to allow the widget to fit the child content.
  final bool fitContent;

  /// Controls the cross axis alignment for the bullet and list item content
  /// in lists.
  ///
  /// Defaults to [MarkdownListItemCrossAxisAlignment.baseline], which
  /// does not allow for intrinsic height measurements.
  final MarkdownListItemCrossAxisAlignment listItemCrossAxisAlignment;

  /// Whether to keep the spaces at the end of a line and at the start of the
  /// next line around a soft line break.
  ///
  /// When false (the default) those spaces are removed, as the Markdown
  /// specification requires. The line break itself is always kept: soft line
  /// breaks render as line breaks (CommonMark allows either a space or a line
  /// break, and a Flutter reader expects the line they typed).
  final bool softLineBreak;

  /// Whether to keep block separators when text is copied from several blocks.
  ///
  /// When true, the content is wrapped in a [SelectionContainer] whose
  /// [NewlineJoiningSelectionDelegate] joins consecutive blocks with newlines
  /// (or a space between selectables on the same line) instead of
  /// concatenating them into one run-on line (flutter/flutter#104548). Useful
  /// when the Markdown is placed inside a [SelectionArea].
  ///
  /// Only takes effect for content laid out without a [Scrollable] ancestor
  /// between it and the [SelectionArea]: a [Scrollable] hosts its own
  /// [SelectionContainer] for its children, so the blocks inside one cannot
  /// be joined by this delegate.
  ///
  /// Defaults to false.
  final bool joinSelectedBlocks;

  /// Whether to relax the CommonMark delimiter rules for `**strong**` runs
  /// whose closing delimiter is directly followed by an attached suffix.
  ///
  /// In languages that attach particles to a preceding phrase (Korean
  /// `**"책 5권"**처럼`, Japanese `**「本」**のように`), the closing run is
  /// preceded by punctuation and followed by a non-whitespace,
  /// non-punctuation character. CommonMark then does not treat the run as
  /// right-flanking, so the `**` markers render literally. With this enabled,
  /// such a run closes the strong emphasis and the suffix stays normal text.
  ///
  /// This only affects `**` runs that the standard parser leaves literal for
  /// that reason; every other document, including code spans, renders
  /// exactly as before. Defaults to false, preserving CommonMark compliance.
  final bool relaxedEmphasis;

  /// Whether in-page anchor links (`[text](#fragment)`) scroll to the matching
  /// heading instead of being delivered to [onTapLink].
  ///
  /// Every heading (`h1`–`h6`) gets a GitHub-style anchor id derived from its
  /// plain text (`## Developer Tools` becomes `developer-tools`), with `-1`,
  /// `-2`, … appended to repeated headings. A tapped link whose fragment
  /// matches one of those ids scrolls the heading into view through the nearest
  /// enclosing scrollable, and [onTapLink] is not called for it. A fragment
  /// that matches no heading keeps the old behaviour and is passed to
  /// [onTapLink].
  ///
  /// A target in a lazily laid out [Markdown] list is located by scrolling the
  /// list until it is built, so links work whatever their distance from the
  /// heading. Defaults to true.
  final bool anchorLinks;

  /// The maximum number of lines a text block may occupy.
  ///
  /// Applies to each rendered text block, not to the document as a whole: a
  /// Markdown document is built from many independent text widgets (one per
  /// paragraph, header, list item, table cell, ...), and each one is limited
  /// on its own. Combine it with [overflow] to decide what happens to the
  /// text that does not fit.
  ///
  /// Defaults to null, which lays out every line.
  final int? maxLines;

  /// How a text block that exceeds [maxLines] is painted.
  ///
  /// Defaults to null, which keeps the inherited [DefaultTextStyle.overflow]
  /// (a clip unless an ancestor overrides it). The per-block
  /// [SelectableText] path ignores it: [SelectableText] has no overflow
  /// parameter, so selectable text is truncated but never ellipsised.
  final TextOverflow? overflow;

  /// Subclasses should override this function to display the given children,
  /// which are the parsed representation of [data].
  @protected
  Widget build(BuildContext context, List<Widget>? children);

  @override
  State<MarkdownWidget> createState() => _MarkdownWidgetState();
}
