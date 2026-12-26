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

part 'builder/elements.dart';
part 'builder/helpers.dart';
part 'builder/base.dart';
part 'builder/build_ops.dart';
part 'builder/close_ops.dart';
part 'builder/element_build_ops.dart';
part 'builder/layout_ops.dart';
part 'builder/link_targets.dart';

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
  }) : _engine = _MarkdownEngine(
         delegate: delegate,
         selectable: selectable,
         styleSheet: styleSheet,
         imageDirectory: imageDirectory,
         imageBuilder: imageBuilder,
         imageErrorBuilder: imageErrorBuilder,
         videoBuilder: videoBuilder,
         checkboxBuilder: checkboxBuilder,
         bulletBuilder: bulletBuilder,
         builders: builders,
         paddingBuilders: paddingBuilders,
         listItemCrossAxisAlignment: listItemCrossAxisAlignment,
         fitContent: fitContent,
         onSelectionChanged: onSelectionChanged,
         onTapText: onTapText,
         forceStrutHeight: forceStrutHeight,
         contextMenuBuilder: contextMenuBuilder,
         selectionControls: selectionControls,
         selectionArea: selectionArea,
         softLineBreak: softLineBreak,
         hasLinkTapHandler: hasLinkTapHandler,
         isTappableLink: isTappableLink,
         anchorKeys: anchorKeys,
         maxLines: maxLines,
         overflow: overflow,
       );

  /// The position in [build]'s returned list of every heading anchor widget.
  ///
  /// Filled by [build]. A heading nested inside another block is mapped to the
  /// index of its top-level ancestor.
  Map<String, int> get anchorIndices => _engine.anchorIndices;

  /// Returns widgets that display the given Markdown nodes.
  ///
  /// The returned widgets are typically used as children in a [ListView].
  List<Widget> build(List<md.Node> nodes) => _engine.build(nodes);

  @override
  bool visitElementBefore(md.Element element) => _engine.visitElementBefore(element);

  /// Returns the text, if any, from [element] and its descendants.
  String? extractTextFromElement(md.Node element) => _engine.extractTextFromElement(element);

  @override
  void visitText(md.Text text) => _engine.visitText(text);

  @override
  void visitElementAfter(md.Element element) => _engine.visitElementAfter(element);

  /// Video file extensions recognized by [_isVideoUri].
  static const Set<String> videoExtensions = <String>{'mp4', 'm4v', 'mov', 'webm', 'ogv'};

  final _MarkdownEngine _engine;
}

/// The build engine: holds the mutable build state and the tree-walking
/// logic, and is shared by [MarkdownBuilder]'s public entry points.
class _MarkdownEngine extends _MarkdownBuilderBase with _BuildOps, _CloseOps, _ElementBuildOps, _LayoutOps {
  /// Creates an engine initialized with the given configuration.
  _MarkdownEngine({
    required super.delegate,
    required super.selectable,
    required super.styleSheet,
    required super.imageDirectory,
    required super.imageBuilder,
    super.imageErrorBuilder,
    super.videoBuilder,
    required super.checkboxBuilder,
    required super.bulletBuilder,
    required super.builders,
    required super.paddingBuilders,
    required super.listItemCrossAxisAlignment,
    super.fitContent,
    super.onSelectionChanged,
    super.onTapText,
    super.forceStrutHeight,
    super.contextMenuBuilder,
    super.selectionControls,
    super.selectionArea,
    super.softLineBreak,
    super.hasLinkTapHandler,
    super.isTappableLink,
    super.anchorKeys,
    super.maxLines,
    super.overflow,
  });
}
