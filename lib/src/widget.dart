// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' as sdk_material;
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:markdown/markdown.dart' as md;

import '../zuraffa_markdown.dart';
import '_functions_io.dart' if (dart.library.js_interop) '_functions_web.dart';
import 'anchor.dart';

/// Signature for callbacks used by [MarkdownWidget] when
/// [MarkdownWidget.selectable] is set to true and the user changes selection.
///
/// The callback will return the entire block of text available for selection,
/// along with the current [selection] and the [cause] of the selection change.
/// This is a wrapper of [SelectionChangedCallback] with additional context
/// [text] for the caller to process.
///
/// Used by [MarkdownWidget.onSelectionChanged]
typedef MarkdownOnSelectionChangedCallback = void Function(
  String? text,
  TextSelection selection,
  SelectionChangedCause? cause,
);

/// Signature for callbacks used by [MarkdownWidget] when the user taps a link.
/// The callback will return the link text, destination, and title from the
/// Markdown link tag in the document.
///
/// Used by [MarkdownWidget.onTapLink].
typedef MarkdownTapLinkCallback = void Function(String text, String? href, String title);

/// Signature for custom image widget.
///
/// Used by [MarkdownWidget.imageBuilder]
typedef MarkdownImageBuilder = Widget Function(Uri uri, String? title, String? alt);

/// Signature for custom video widget.
///
/// [alt] is the image's alt text for `img` elements, and the link text for
/// `a` elements.
///
/// Used by [MarkdownWidget.videoBuilder]
typedef MarkdownVideoBuilder = Widget Function(Uri uri, String? title, String? alt);

/// Signature for custom checkbox widget.
///
/// Used by [MarkdownWidget.checkboxBuilder]
typedef MarkdownCheckboxBuilder = Widget Function(bool value);

/// Signature for custom bullet widget.
///
/// Used by [MarkdownWidget.bulletBuilder]
typedef MarkdownBulletBuilder = Widget Function(MarkdownBulletParameters parameters);

/// An parameters of [MarkdownBulletBuilder].
///
/// Used by [MarkdownWidget.bulletBuilder]
class MarkdownBulletParameters {
  /// Creates a new instance of [MarkdownBulletParameters].
  const MarkdownBulletParameters({required this.index, required this.style, required this.nestLevel});

  /// The index of the bullet on that nesting level.
  final int index;

  /// The style of the bullet.
  final BulletStyle style;

  /// The nest level of the bullet.
  final int nestLevel;
}

/// Enumeration sent to the user when calling [MarkdownBulletBuilder]
///
/// Use this to differentiate the bullet styling when building your own.
enum BulletStyle {
  /// An ordered list.
  orderedList,

  /// An unordered list.
  unorderedList,
}

/// Creates a format [TextSpan] given a string.
///
/// Used by [MarkdownWidget] to highlight the contents of `pre` elements.
abstract class SyntaxHighlighter {
  // ignore: one_member_abstracts
  /// Returns the formatted [TextSpan] for the given string.
  TextSpan format(String source);
}

/// An interface for an element builder.
abstract class MarkdownElementBuilder {
  /// For block syntax has to return true.
  ///
  /// By default returns false.
  bool isBlockElement() => false;

  /// Called when an Element has been reached, before its children have been
  /// visited.
  void visitElementBefore(md.Element element) {}

  /// Called when a text node has been reached.
  ///
  /// If [MarkdownWidget.styleSheet] has a style of this tag, will passing
  /// to [preferredStyle].
  ///
  /// If you needn't build a widget, return null.
  Widget? visitText(md.Text text, TextStyle? preferredStyle) => null;

  /// Called when an Element has been reached, after its children have been
  /// visited.
  ///
  /// If [MarkdownWidget.styleSheet] has a style with this tag, it will be
  /// passed as [preferredStyle].
  ///
  /// If parent element has [TextStyle] set, it will be passed as
  /// [parentStyle].
  ///
  /// If a widget build isn't needed, return null.
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    return visitElementAfter(element, preferredStyle);
  }

  /// Called when an Element has been reached, after its children have been
  /// visited, with the widget built for those children.
  ///
  /// [child] is the widget the default rendering would use for the element's
  /// children: a [Column] of the children's widgets for a block element, or
  /// `null` when the element produced no child widgets.
  ///
  /// Override this instead of [visitElementAfterWithContext] when the custom
  /// widget must wrap the Markdown rendered inside the element — for example
  /// a custom block syntax whose body is parsed as Markdown.
  ///
  /// If a widget build isn't needed, return null.
  Widget? visitElementAfterWithContextAndChild(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
    Widget? child,
  ) {
    return visitElementAfterWithContext(context, element, preferredStyle, parentStyle);
  }

  /// Called when an Element has been reached, after its children have been
  /// visited.
  ///
  /// If [MarkdownWidget.styleSheet] has a style of this tag, will passing
  /// to [preferredStyle].
  ///
  /// If you needn't build a widget, return null.
  @Deprecated('Use visitElementAfterWithContext() instead.')
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) => null;
}

/// Enum to specify which theme being used when creating [MarkdownStyleSheet]
///
/// [material] - create MarkdownStyleSheet based on MaterialTheme
/// [cupertino] - create MarkdownStyleSheet based on CupertinoTheme
/// [platform] - create MarkdownStyleSheet based on the Platform where the
/// is running on. Material on Android and Cupertino on iOS
enum MarkdownStyleSheetBaseTheme {
  /// Creates a MarkdownStyleSheet based on MaterialTheme.
  material,

  /// Creates a MarkdownStyleSheet based on CupertinoTheme.
  cupertino,

  /// Creates a MarkdownStyleSheet whose theme is based on the current platform.
  platform,
}

/// Enumeration of alignment strategies for the cross axis of list items.
enum MarkdownListItemCrossAxisAlignment {
  /// Uses [CrossAxisAlignment.baseline] for the row the bullet and the list
  /// item are placed in.
  ///
  /// This alignment will ensure that the bullet always lines up with
  /// the list text on the baseline.
  ///
  /// However, note that this alignment does not support intrinsic height
  /// measurements because [RenderFlex] does not support it for
  /// [CrossAxisAlignment.baseline]. A widget that needs its height measured
  /// intrinsically (for example a [MarkdownBody] inside a [SliverFillRemaining]
  /// with `hasScrollBody: false`) can therefore fail to lay out; use [start]
  /// in those cases.
  ///
  /// See also:
  /// * [start], which allows for intrinsic height measurements.
  baseline,

  /// Uses [CrossAxisAlignment.start] for the row the bullet and the list item
  /// are placed in.
  ///
  /// This alignment will ensure that intrinsic height measurements work.
  ///
  /// However, note that this alignment might not line up the bullet with the
  /// list text in the way you would expect in certain scenarios, for example
  /// when the bullet and the first line of the item use different font sizes.
  ///
  /// See also:
  /// * [baseline], which will position the bullet and list item on the
  ///   baseline.
  start,
}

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
  // Heading anchor ids registered by the last parse, with the key of each
  // heading's block widget and the index of its top-level block in the list.
  final Map<String, GlobalKey> _anchorKeys = <String, GlobalKey>{};
  final Map<String, int> _anchorIndices = <String, int>{};
  // A newer anchor tap cancels the scroll search of an older one.
  int _anchorScrollGeneration = 0;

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
        !listEquals(widget.inlineSyntaxes, oldWidget.inlineSyntaxes)) {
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
    _anchorScrollGeneration++;
    _anchorKeys.clear();
    _anchorIndices.clear();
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
      anchorKeys: widget.anchorLinks ? _anchorKeys : null,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );

    _children = builder.build(astNodes);
    _anchorIndices.addAll(builder.anchorIndices);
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
        if (_handleAnchorTap(href)) {
          return;
        }
        if (widget.onTapLink != null) {
          widget.onTapLink!(text, href, title);
        }
      };
    _recognizers.add(recognizer);
    return recognizer;
  }

  /// Handles a tapped `#fragment` link, returning true when it was an anchor.
  ///
  /// A fragment that matches no heading returns false so [onTapLink] keeps
  /// receiving it, exactly as before anchor support existed.
  bool _handleAnchorTap(String? href) {
    if (!widget.anchorLinks || href == null || !href.startsWith('#')) {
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
      // Unreachable in this layout: leave the tap to onTapLink rather than
      // swallowing it.
      return false;
    }
    unawaited(_scrollToAnchor(anchor));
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

  Future<void> _scrollToAnchor(String anchor) async {
    final GlobalKey? key = _anchorKeys[anchor];
    if (key == null) {
      return;
    }
    final int generation = ++_anchorScrollGeneration;
    if (key.currentContext == null) {
      await _revealAnchor(anchor, key, generation);
      if (!mounted || generation != _anchorScrollGeneration) {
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
  Future<void> _revealAnchor(String anchor, GlobalKey key, int generation) async {
    final int? targetIndex = _anchorIndices[anchor];
    final ScrollableState? scrollable = _anchorScrollable();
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
        if (!mounted || generation != _anchorScrollGeneration) {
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
          // Built: the next layout pass attaches its context and
          // ensureVisible finishes the job.
          return;
        }
      }
    } finally {
      if (!revealed && key.currentContext == null && mounted && generation == _anchorScrollGeneration) {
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
  ScrollableState? _anchorScrollable() {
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

/// A non-scrolling widget that parses and displays Markdown.
///
/// Supports all GitHub Flavored Markdown from the
/// [specification](https://github.github.com/gfm/).
///
/// See also:
///
///  * [Markdown], which is a scrolling container of Markdown.
///  * <https://github.github.com/gfm/>
class MarkdownBody extends MarkdownWidget {
  /// Creates a non-scrolling widget that parses and displays Markdown.
  const MarkdownBody({
    super.key,
    required super.data,
    super.selectable,
    super.styleSheet,
    super.styleSheetTheme = null,
    super.syntaxHighlighter,
    super.onSelectionChanged,
    super.onTapLink,
    super.onTapText,
    super.forceStrutHeight,
    super.contextMenuBuilder,
    super.selectionControls,
    super.imageDirectory,
    super.blockSyntaxes,
    super.inlineSyntaxes,
    super.extensionSet,
    super.imageBuilder,
    super.imageErrorBuilder,
    super.videoBuilder,
    super.checkboxBuilder,
    super.bulletBuilder,
    super.builders,
    super.paddingBuilders,
    super.listItemCrossAxisAlignment,
    this.shrinkWrap = true,
    super.fitContent = true,
    super.softLineBreak,
    super.joinSelectedBlocks,
    super.relaxedEmphasis,
    super.anchorLinks,
    super.maxLines,
    super.overflow,
  });

  /// If [shrinkWrap] is `true`, [MarkdownBody] will take the minimum height
  /// that wraps its content. Otherwise, [MarkdownBody] will expand to the
  /// maximum allowed height.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context, List<Widget>? children) {
    if (children!.length == 1 && shrinkWrap) {
      return children.single;
    }
    return Column(
      mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: fitContent ? CrossAxisAlignment.start : CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// A scrolling widget that parses and displays Markdown.
///
/// Supports all GitHub Flavored Markdown from the
/// [specification](https://github.github.com/gfm/).
///
/// See also:
///
///  * [MarkdownBody], which is a non-scrolling container of Markdown.
///  * <https://github.github.com/gfm/>
class Markdown extends MarkdownWidget {
  /// Creates a scrolling widget that parses and displays Markdown.
  const Markdown({
    super.key,
    required super.data,
    super.selectable,
    super.styleSheet,
    super.styleSheetTheme = null,
    super.syntaxHighlighter,
    super.onSelectionChanged,
    super.onTapLink,
    super.onTapText,
    super.forceStrutHeight,
    super.contextMenuBuilder,
    super.selectionControls,
    super.imageDirectory,
    super.blockSyntaxes,
    super.inlineSyntaxes,
    super.extensionSet,
    super.imageBuilder,
    super.imageErrorBuilder,
    super.videoBuilder,
    super.checkboxBuilder,
    super.bulletBuilder,
    super.builders,
    super.paddingBuilders,
    super.listItemCrossAxisAlignment,
    this.padding = const EdgeInsetsGeometry.all(16.0),
    this.controller,
    this.physics,
    this.shrinkWrap = false,
    this.noScroll = false,
    super.softLineBreak,
    super.joinSelectedBlocks,
    super.relaxedEmphasis,
    super.anchorLinks,
    super.maxLines,
    super.overflow,
  });

  /// The amount of space by which to inset the children.
  final EdgeInsetsGeometry padding;

  /// An object that can be used to control the position to which this scroll view is scrolled.
  ///
  /// See also: [ScrollView.controller]
  final ScrollController? controller;

  /// How the scroll view should respond to user input.
  ///
  /// See also: [ScrollView.physics]
  final ScrollPhysics? physics;

  /// Whether the extent of the scroll view in the scroll direction should be
  /// determined by the contents being viewed.
  ///
  /// See also: [ScrollView.shrinkWrap]
  final bool shrinkWrap;

  /// If true, the markdown is rendered in a non-scrolling [Column] instead of
  /// a scrolling [ListView]. Use this when the widget is already inside a
  /// scrolling parent.
  final bool noScroll;

  @override
  Widget build(BuildContext context, List<Widget>? children) {
    if (noScroll) {
      final List<Widget> childrenWithPadding = <Widget>[];
      for (final Widget child in children ?? <Widget>[]) {
        childrenWithPadding.add(Padding(padding: padding, child: child));
      }
      return Column(children: childrenWithPadding);
    }
    return ListView(
      padding: padding,
      controller: controller,
      physics: physics,
      shrinkWrap: shrinkWrap,
      children: children!,
    );
  }
}

/// Recognises the inline HTML line-break tags `<br>`, `<br/>` and `<br />` and
/// emits a `br` element, which the builder renders as a newline.
///
/// The Markdown parser treats inline HTML as literal text, so without this the
/// tag is displayed verbatim. Inline syntaxes are never evaluated inside code
/// spans or code blocks, so `<br>` there stays literal.
class _BrSyntax extends md.InlineSyntax {
  _BrSyntax() : super(r'<br\s*/?>', startCharacter: 0x3C, caseSensitive: false);

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element('br', <md.Node>[]));
    return true;
  }
}

/// Recognises a strong emphasis run closed and immediately reopened by four
/// asterisks, where the reopened run ends in punctuation: `**word****:**`.
///
/// The Markdown parser treats the `****` as a closing run only, so it closes
/// the emphasis and leaves the remaining `**` as literal text
/// (`<strong>word</strong>**:**`). Splitting the run into a close and an open
/// keeps the punctuation bold instead: `<strong>word:</strong>`.
/// Inline syntaxes are never evaluated inside code spans or code blocks, so
/// asterisks there stay literal.
class _AsteriskRunSyntax extends md.InlineSyntax {
  // The content must end in a non-space so the `****` run closes the emphasis
  // (a left-flanking run opens instead), and the trailing `**` must not open a
  // later strong run (`(?!\w)`) or it would strand that run's closer.
  _AsteriskRunSyntax() : super(r'\*\*([^*\n]*?[^\s*])\*\*\*\*([^\w\s*]+)\*\*(?!\w)', startCharacter: 0x2A);

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    // Parse the merged content so any inline markup inside it still renders.
    final List<md.Node> children = parser.document.parseInline('${match[1]}${match[2]}');
    parser.addNode(md.Element('strong', children));
    return true;
  }
}

/// Recognises a strong emphasis run whose closing delimiter CommonMark
/// rejects only because an attached suffix follows it: `**"text"**처럼`.
///
/// The closing run is preceded by punctuation (the quote) and followed by a
/// non-whitespace, non-punctuation character (the particle), so it is not
/// right-flanking and the standard parser leaves both markers literal. This
/// syntax closes the run anyway, keeping the suffix as normal text, and only
/// for that exact shape: an opener the flanking rules accept, content ending
/// in punctuation, an attached suffix, and neither delimiter
/// backslash-escaped. Inline syntaxes are never evaluated inside code spans
/// or code blocks, so asterisks there stay literal.
///
/// Opt-in through [MarkdownWidget.relaxedEmphasis].
class _RelaxedStrongEmphasisSyntax extends md.InlineSyntax {
  _RelaxedStrongEmphasisSyntax() : super(r'\*\*([^*\n]+?)\*\*', startCharacter: 0x2A);

  @override
  bool tryMatch(md.InlineParser parser, [int? startMatchPos]) {
    startMatchPos ??= parser.pos;
    final Match? match = pattern.matchAsPrefix(parser.source, startMatchPos);
    if (match == null || !_relaxes(parser.source, startMatchPos, match)) {
      return false;
    }
    parser.writeText();
    onMatch(parser, match);
    parser.consume(match[0]!.length);
    return true;
  }

  /// Whether [match] is the suffix-attached shape the flanking rules reject.
  bool _relaxes(String source, int start, Match match) {
    // A backslash-escaped delimiter is literal text, never emphasis.
    if (start > 0 && source[start - 1] == '\\') {
      return false;
    }
    final String content = match[1]!;
    final String first = content.substring(0, 1);
    final String last = content.substring(content.length - 1);
    // The opener must be able to open emphasis under the flanking rules.
    if (!_canOpen(source, start, first)) {
      return false;
    }
    // Only a punctuation-preceded closer is blocked by the flanking rules.
    if (!md.DelimiterRun.unicodePunctuationPattern.hasMatch(last) || last == '\\') {
      return false;
    }
    // [Match.end] is already an absolute index into [source].
    final int after = match.end;
    if (after >= source.length) {
      return false;
    }
    final String next = source.substring(after, after + 1);
    // Whitespace or punctuation after the run already makes it right-flanking.
    return !md.DelimiterRun.unicodeWhitespace.contains(next) &&
        !md.DelimiterRun.unicodePunctuationPattern.hasMatch(next);
  }

  /// Whether the `**` opener at [start] can open a strong run under
  /// CommonMark's flanking rules (strong emphasis never allows intraword
  /// delimiters).
  static bool _canOpen(String source, int start, String first) {
    final String? before = start == 0 ? null : source.substring(start - 1, start);
    final bool precededByWhitespace = before == null || md.DelimiterRun.unicodeWhitespace.contains(before);
    final bool precededByPunctuation =
        before != null && !precededByWhitespace && md.DelimiterRun.unicodePunctuationPattern.hasMatch(before);
    final bool followedByWhitespace = md.DelimiterRun.unicodeWhitespace.contains(first);
    final bool followedByPunctuation =
        !followedByWhitespace && md.DelimiterRun.unicodePunctuationPattern.hasMatch(first);
    final bool isLeftFlanking =
        !followedByWhitespace && (!followedByPunctuation || precededByWhitespace || precededByPunctuation);
    final bool isRightFlanking =
        !precededByWhitespace && (!precededByPunctuation || followedByWhitespace || followedByPunctuation);
    return isLeftFlanking && (!isRightFlanking || precededByPunctuation);
  }

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    // Parse the content so any inline markup inside it still renders.
    final List<md.Node> children = parser.document.parseInline(match[1]!);
    parser.addNode(md.Element('strong', children));
    return true;
  }
}

/// Parse [task list items](https://github.github.com/gfm/#task-list-items-extension-).
///
/// This class is no longer used as Markdown now supports checkbox syntax natively.
@Deprecated('Use [OrderedListWithCheckBoxSyntax] or [UnorderedListWithCheckBoxSyntax]')
class TaskListSyntax extends md.InlineSyntax {
  /// Creates a new instance.
  @Deprecated('Use [OrderedListWithCheckBoxSyntax] or [UnorderedListWithCheckBoxSyntax]')
  TaskListSyntax() : super(_pattern);

  static const String _pattern = r'^ *\[([ xX])\] +';

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final md.Element el = md.Element.withTag('input');
    el.attributes['type'] = 'checkbox';
    el.attributes['disabled'] = 'true';
    el.attributes['checked'] = '${match[1]!.trim().isNotEmpty}';
    parser.addNode(el);
    return true;
  }
}

/// An interface for an padding builder for element.
abstract class MarkdownPaddingBuilder {
  /// Called when an Element has been reached, before its children have been
  /// visited.
  void visitElementBefore(md.Element element) {}

  /// Called when a widget node has been rendering and need tag padding.
  EdgeInsets getPadding() => EdgeInsets.zero;
}

/// Parses a thematic break (`---`, `***`, `___` and spaced variants) as a
/// horizontal rule even when the preceding line is paragraph text.
///
/// CommonMark hands a `---` line that follows a paragraph to
/// [md.SetextHeaderSyntax], which turns the paragraph into an `<h2>`. Users
/// read that line as a rule (issue #75), so this syntax is registered ahead of
/// the standard ones and interrupts the paragraph as a rule instead. `===`
/// setext headings are unaffected because `=` is not a thematic break.
class _ThematicBreakSyntax extends md.BlockSyntax {
  const _ThematicBreakSyntax();

  static const md.HorizontalRuleSyntax _rule = md.HorizontalRuleSyntax();

  @override
  RegExp get pattern => _rule.pattern;

  @override
  md.Node parse(md.BlockParser parser) => _rule.parse(parser);
}

/// Parses a [_blankLineMarker] line as a `blankline` element.
///
/// [_withPreservedBlankLines] injects the sentinel for every extra blank line
/// the block parser would collapse. Turning it into an element here keeps the
/// sentinel out of the text the builder renders: the builder draws the element
/// as exactly one line of empty space instead of a paragraph.
class _BlankLineSyntax extends md.BlockSyntax {
  const _BlankLineSyntax();

  @override
  RegExp get pattern => RegExp('^$_blankLineMarker[ \t]*\$');

  @override
  md.Node parse(md.BlockParser parser) {
    parser.advance();
    return md.Element('blankline', <md.Node>[]);
  }
}

/// Zero-width space sentinel for a preserved blank line.
///
/// [_BlankLineSyntax] turns a line holding only this character into a
/// `blankline` element, which the builder renders as pure vertical space: the
/// sentinel never reaches the widget tree, so it is not rendered, copied or
/// reported to a selection callback.
const String _blankLineMarker = '\u200B';

final RegExp _fencePattern = RegExp(r'^ {0,3}(`{3,}|~{3,})(.*)$');
final RegExp _containerLinePattern = RegExp(r'^(\t| {0,3}([-*+]|\d{1,9}[.)])(\s|$)| {0,3}>| {0,3}\|| )');

/// Re-inserts blank lines the Markdown block parser would collapse.
///
/// The parser treats any run of blank lines as one block separator, so three
/// or four newlines render exactly like two. For each run of two or more blank
/// lines between two top-level blocks, this keeps the first as the normal
/// separator and turns every extra one into a [_blankLineMarker] line, which
/// [_BlankLineSyntax] parses as a `blankline` element. Fenced code blocks are
/// left byte-for-byte untouched, and runs that touch a list, blockquote, table
/// or indented continuation are skipped so the inserted line cannot break a
/// container block apart.
List<String> _withPreservedBlankLines(List<String> lines) {
  final List<String> result = <String>[];
  String? fence;
  int index = 0;
  while (index < lines.length) {
    final String line = lines[index];
    final RegExpMatch? fenceMatch = _fencePattern.firstMatch(line);
    if (fenceMatch != null) {
      final String marker = fenceMatch.group(1)!;
      final String info = fenceMatch.group(2) ?? '';
      if (fence == null) {
        // CommonMark: a backtick fence's info string must not contain a
        // backtick, otherwise the line is ordinary text.
        if (marker[0] != '`' || !info.contains('`')) {
          fence = marker;
        }
      } else if (marker[0] == fence[0] && marker.length >= fence.length && info.trim().isEmpty) {
        // Only a closing fence ends the block: same character, at least as
        // many markers as the opener, and no info string.
        fence = null;
      }
      result.add(line);
      index++;
      continue;
    }
    if (fence != null || line.trim().isNotEmpty) {
      result.add(line);
      index++;
      continue;
    }
    int end = index;
    while (end < lines.length && lines[end].trim().isEmpty) {
      end++;
    }
    final int run = end - index;
    final String? previous = result.isEmpty ? null : result.last;
    final String? next = end < lines.length ? lines[end] : null;
    final bool preserve =
        run >= 2 &&
        previous != null &&
        next != null &&
        !_containerLinePattern.hasMatch(previous) &&
        !_containerLinePattern.hasMatch(next);
    if (preserve) {
      result.add('');
      for (int extra = 1; extra < run; extra++) {
        result.add(_blankLineMarker);
        result.add('');
      }
    } else {
      result.addAll(lines.sublist(index, end));
    }
    index = end;
  }
  return result;
}
