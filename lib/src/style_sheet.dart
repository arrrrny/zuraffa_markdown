// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:cupertino_ui/cupertino_ui.dart';
// The SDK Material library is deprecated as of Flutter 3.47, but applications that
// have not migrated to `material_ui` still insert its theme ancestor, so the
// package keeps reading it.
import 'package:flutter/cupertino.dart' as sdk_cupertino;
import 'package:flutter/material.dart' as sdk;
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_ui/dynamic_ui.dart';

part 'style_sheet/sheet_helpers.dart';
part 'style_sheet/sheet_builders.dart';
part 'style_sheet/sheet_methods.dart';

/// Defines which [TextStyle] objects to use for which Markdown elements.
class MarkdownStyleSheet {
  /// Creates an explicit mapping of [TextStyle] objects to Markdown elements.
  MarkdownStyleSheet({
    this.a,
    this.p,
    this.pPadding,
    this.code,
    this.h1,
    this.h1Padding,
    this.h2,
    this.h2Padding,
    this.h3,
    this.h3Padding,
    this.h4,
    this.h4Padding,
    this.h5,
    this.h5Padding,
    this.h6,
    this.h6Padding,
    this.em,
    this.strong,
    this.del,
    this.blockquote,
    this.img,
    this.checkbox,
    this.blockSpacing,
    Map<String, double>? blockSpacingByTag,
    this.listIndent,
    this.listBullet,
    this.listBulletPadding,
    this.listBulletTextAlign,
    this.listSpacing,
    this.listPadding,
    this.tableHead,
    this.tableBody,
    this.tableHeadAlign,
    this.tablePadding,
    this.tableBorder,
    this.tableColumnWidth,
    this.tableMaxColumnWidth,
    this.tableScrollbarThumbVisibility,
    this.tableCellsPadding,
    this.tableCellsDecoration,
    this.tableHeadCellsPadding,
    this.tableHeadCellsDecoration,
    this.tableVerticalAlignment = TableCellVerticalAlignment.middle,
    this.blockquotePadding,
    this.blockquoteDecoration,
    this.codeblockPadding,
    this.codeblockDecoration,
    this.horizontalRuleDecoration,
    this.textAlign = WrapAlignment.start,
    this.h1Align = WrapAlignment.start,
    this.h2Align = WrapAlignment.start,
    this.h3Align = WrapAlignment.start,
    this.h4Align = WrapAlignment.start,
    this.h5Align = WrapAlignment.start,
    this.h6Align = WrapAlignment.start,
    this.unorderedListAlign = WrapAlignment.start,
    this.orderedListAlign = WrapAlignment.start,
    this.blockquoteAlign = WrapAlignment.start,
    this.codeblockAlign = WrapAlignment.start,
    this.superscriptFontFeatureTag,
    this.strutStyle,
    @Deprecated('Use textScaler instead.') this.textScaleFactor,
    TextScaler? textScaler,
  }) : assert(
         textScaler == null || textScaleFactor == null,
         'textScaleFactor is deprecated and cannot be specified when textScaler is specified.',
       ),
       assert(tableMaxColumnWidth == null || tableMaxColumnWidth >= 0, 'tableMaxColumnWidth must be non-negative.'),
       textScaler =
           textScaler ??
           // Internally, only textScaler is used, so convert the scale factor
           // to a linear scaler.
           (textScaleFactor == null ? null : TextScaler.linear(textScaleFactor)),
       // The map takes part in ==/hashCode, so a caller mutating the map it
       // passed in would silently change this sheet's equality and hash. Copy
       // (and freeze) it instead of storing the reference.
       blockSpacingByTag = blockSpacingByTag == null ? null : Map<String, double>.unmodifiable(blockSpacingByTag),
       _styles = <String, TextStyle?>{
         'a': a,
         'p': p,
         'li': p,
         'code': code,
         'pre': p,
         'h1': h1,
         'h2': h2,
         'h3': h3,
         'h4': h4,
         'h5': h5,
         'h6': h6,
         'em': em,
         'strong': strong,
         'del': del,
         'blockquote': blockquote,
         'img': img,
         'table': p,
         'th': tableHead,
         'tr': tableBody,
         'td': tableBody,
       };

  /// Creates a [MarkdownStyleSheet] from the [TextStyle]s in the provided [ThemeData].
  factory MarkdownStyleSheet.fromTheme(ThemeData theme) => _buildFromTheme(theme);

  /// Creates a [MarkdownStyleSheet] from the [TextStyle]s in the provided
  /// [sdk.ThemeData].
  ///
  /// An application that still uses the SDK's `MaterialApp` inserts the SDK's own
  /// theme ancestor, which `material_ui`'s `Theme.of` cannot see. Without this
  /// factory such an application would silently fall back to `material_ui`'s
  /// built-in default theme and lose its own colours and typography.
  factory MarkdownStyleSheet.fromSdkTheme(sdk.ThemeData theme) => _buildFromSdkTheme(theme);

  /// Creates a [MarkdownStyleSheet] from a v8 semantic token set.
  ///
  /// The v8 UI layer never carries a raw color in an AST style: it names a
  /// semantic token and resolves it against [ZfaThemeTokens] at render time.
  /// This factory is the Markdown renderer's side of that contract - every
  /// text style, color and spacing step is looked up by its semantic name,
  /// with the same defaults [fromTheme] uses when a token is absent.
  factory MarkdownStyleSheet.fromZfaTokens(ZfaThemeTokens tokens) => _buildFromZfaTokens(tokens);

  /// Creates a [MarkdownStyleSheet] from the [TextStyle]s in the provided [CupertinoThemeData].
  factory MarkdownStyleSheet.fromCupertinoTheme(CupertinoThemeData theme) => _buildFromCupertinoTheme(theme);

  /// Creates a [MarkdownStyleSheet] from the provided SDK [CupertinoThemeData].
  ///
  /// The SDK-Cupertino counterpart of [fromCupertinoTheme], for applications
  /// still on the SDK's `CupertinoApp` — see [fromSdkTheme].
  factory MarkdownStyleSheet.fromSdkCupertinoTheme(sdk_cupertino.CupertinoThemeData theme) =>
      _buildFromSdkCupertinoTheme(theme);

  /// Creates a [MarkdownStyle] from the [TextStyle]s in the provided [ThemeData].
  ///
  /// This constructor uses larger fonts for the headings than in
  /// [MarkdownStyle.fromTheme].
  factory MarkdownStyleSheet.largeFromTheme(ThemeData theme) => _buildLargeFromTheme(theme);

  /// Creates a [MarkdownStyleSheet] from the [TextStyle]s in the provided
  /// [sdk.ThemeData], with the larger heading fonts of [largeFromTheme].
  ///
  /// The SDK-theme counterpart of [largeFromTheme], for applications still on the
  /// SDK's `MaterialApp` — see [fromSdkTheme].
  factory MarkdownStyleSheet.largeFromSdkTheme(sdk.ThemeData theme) => _buildLargeFromSdkTheme(theme);

  /// Creates a [MarkdownStyleSheet] based on the current style, with the
  /// provided parameters overridden.
  MarkdownStyleSheet copyWith({
    TextStyle? a,
    TextStyle? p,
    EdgeInsets? pPadding,
    TextStyle? code,
    TextStyle? h1,
    EdgeInsets? h1Padding,
    TextStyle? h2,
    EdgeInsets? h2Padding,
    TextStyle? h3,
    EdgeInsets? h3Padding,
    TextStyle? h4,
    EdgeInsets? h4Padding,
    TextStyle? h5,
    EdgeInsets? h5Padding,
    TextStyle? h6,
    EdgeInsets? h6Padding,
    TextStyle? em,
    TextStyle? strong,
    TextStyle? del,
    TextStyle? blockquote,
    TextStyle? img,
    TextStyle? checkbox,
    double? blockSpacing,
    Map<String, double>? blockSpacingByTag,
    double? listIndent,
    TextStyle? listBullet,
    EdgeInsets? listBulletPadding,
    TextAlign? listBulletTextAlign,
    double? listSpacing,
    EdgeInsets? listPadding,
    TextStyle? tableHead,
    TextStyle? tableBody,
    TextAlign? tableHeadAlign,
    EdgeInsets? tablePadding,
    TableBorder? tableBorder,
    TableColumnWidth? tableColumnWidth,
    double? tableMaxColumnWidth,
    bool? tableScrollbarThumbVisibility,
    EdgeInsets? tableCellsPadding,
    Decoration? tableCellsDecoration,
    EdgeInsets? tableHeadCellsPadding,
    Decoration? tableHeadCellsDecoration,
    TableCellVerticalAlignment? tableVerticalAlignment,
    EdgeInsets? blockquotePadding,
    Decoration? blockquoteDecoration,
    EdgeInsets? codeblockPadding,
    Decoration? codeblockDecoration,
    Decoration? horizontalRuleDecoration,
    WrapAlignment? textAlign,
    WrapAlignment? h1Align,
    WrapAlignment? h2Align,
    WrapAlignment? h3Align,
    WrapAlignment? h4Align,
    WrapAlignment? h5Align,
    WrapAlignment? h6Align,
    WrapAlignment? unorderedListAlign,
    WrapAlignment? orderedListAlign,
    WrapAlignment? blockquoteAlign,
    WrapAlignment? codeblockAlign,
    String? superscriptFontFeatureTag,
    @Deprecated('Use textScaler instead.') double? textScaleFactor,
    TextScaler? textScaler,
    StrutStyle? strutStyle,
  }) => _copyWithImpl(
    this,
    a: a,
    p: p,
    pPadding: pPadding,
    code: code,
    h1: h1,
    h1Padding: h1Padding,
    h2: h2,
    h2Padding: h2Padding,
    h3: h3,
    h3Padding: h3Padding,
    h4: h4,
    h4Padding: h4Padding,
    h5: h5,
    h5Padding: h5Padding,
    h6: h6,
    h6Padding: h6Padding,
    em: em,
    strong: strong,
    del: del,
    blockquote: blockquote,
    img: img,
    checkbox: checkbox,
    blockSpacing: blockSpacing,
    blockSpacingByTag: blockSpacingByTag,
    listIndent: listIndent,
    listBullet: listBullet,
    listBulletPadding: listBulletPadding,
    listBulletTextAlign: listBulletTextAlign,
    listSpacing: listSpacing,
    listPadding: listPadding,
    tableHead: tableHead,
    tableBody: tableBody,
    tableHeadAlign: tableHeadAlign,
    tablePadding: tablePadding,
    tableBorder: tableBorder,
    tableColumnWidth: tableColumnWidth,
    tableMaxColumnWidth: tableMaxColumnWidth,
    tableScrollbarThumbVisibility: tableScrollbarThumbVisibility,
    tableCellsPadding: tableCellsPadding,
    tableCellsDecoration: tableCellsDecoration,
    tableHeadCellsPadding: tableHeadCellsPadding,
    tableHeadCellsDecoration: tableHeadCellsDecoration,
    tableVerticalAlignment: tableVerticalAlignment,
    blockquotePadding: blockquotePadding,
    blockquoteDecoration: blockquoteDecoration,
    codeblockPadding: codeblockPadding,
    codeblockDecoration: codeblockDecoration,
    horizontalRuleDecoration: horizontalRuleDecoration,
    textAlign: textAlign,
    h1Align: h1Align,
    h2Align: h2Align,
    h3Align: h3Align,
    h4Align: h4Align,
    h5Align: h5Align,
    h6Align: h6Align,
    unorderedListAlign: unorderedListAlign,
    orderedListAlign: orderedListAlign,
    blockquoteAlign: blockquoteAlign,
    codeblockAlign: codeblockAlign,
    superscriptFontFeatureTag: superscriptFontFeatureTag,
    textScaleFactor: textScaleFactor,
    textScaler: textScaler,
    strutStyle: strutStyle,
  );

  /// Returns a new text style that is a combination of this style and the given
  /// [other] style.
  MarkdownStyleSheet merge(MarkdownStyleSheet? other) => _mergeImpl(this, other);

  /// The [TextStyle] to use for `a` elements.
  final TextStyle? a;

  /// The [TextStyle] to use for `p` elements.
  final TextStyle? p;

  /// The padding to use for `p` elements.
  final EdgeInsets? pPadding;

  /// The [TextStyle] to use for `code` elements.
  final TextStyle? code;

  /// The [TextStyle] to use for `h1` elements.
  final TextStyle? h1;

  /// The padding to use for `h1` elements.
  final EdgeInsets? h1Padding;

  /// The [TextStyle] to use for `h2` elements.
  final TextStyle? h2;

  /// The padding to use for `h2` elements.
  final EdgeInsets? h2Padding;

  /// The [TextStyle] to use for `h3` elements.
  final TextStyle? h3;

  /// The padding to use for `h3` elements.
  final EdgeInsets? h3Padding;

  /// The [TextStyle] to use for `h4` elements.
  final TextStyle? h4;

  /// The padding to use for `h4` elements.
  final EdgeInsets? h4Padding;

  /// The [TextStyle] to use for `h5` elements.
  final TextStyle? h5;

  /// The padding to use for `h5` elements.
  final EdgeInsets? h5Padding;

  /// The [TextStyle] to use for `h6` elements.
  final TextStyle? h6;

  /// The padding to use for `h6` elements.
  final EdgeInsets? h6Padding;

  /// The [TextStyle] to use for `em` elements.
  final TextStyle? em;

  /// The [TextStyle] to use for `strong` elements.
  final TextStyle? strong;

  /// The [TextStyle] to use for `del` elements.
  final TextStyle? del;

  /// The [TextStyle] to use for `blockquote` elements.
  final TextStyle? blockquote;

  /// The [TextStyle] to use for `img` elements.
  final TextStyle? img;

  /// The [TextStyle] to use for `input` elements.
  final TextStyle? checkbox;

  /// The amount of vertical space to use between block-level elements.
  final double? blockSpacing;

  /// Per-element overrides for [blockSpacing], keyed by Markdown block tag
  /// (`h1`..`h6`, `p`, `li`, `blockquote`, `pre`, `table`, `ul`, `ol`, `hr`, ...).
  ///
  /// The gap between two adjacent blocks is the larger of their two effective
  /// spacings, so an element with a big margin (for example a heading) keeps it
  /// on both sides while ordinary paragraphs stay tight. A tag missing from the
  /// map falls back to [blockSpacing]; inside a list the fallback is
  /// [listSpacing] when set.
  ///
  /// A key is matched against the innermost open block that owns the content,
  /// so text inside a list item is `li` (not the enclosing `ul`/`ol`) and text
  /// inside a paragraph in a blockquote is `p` (not `blockquote`).
  ///
  /// The map is copied and made unmodifiable by the constructor.
  final Map<String, double>? blockSpacingByTag;

  /// The amount of horizontal space to indent list items.
  final double? listIndent;

  /// The [TextStyle] to use for bullets.
  final TextStyle? listBullet;

  /// The padding to use for bullets.
  final EdgeInsets? listBulletPadding;

  /// The [TextAlign] to use for the list marker (the bullet or the ordinal).
  ///
  /// When unset, unordered markers are centred and ordered ordinals are
  /// right-aligned, which keeps the period of a multi-digit number flush with
  /// the item text.
  final TextAlign? listBulletTextAlign;

  /// The amount of vertical space to use between list items.
  ///
  /// Falls back to [blockSpacing] when unset.
  final double? listSpacing;

  /// The padding to use around a list block.
  final EdgeInsets? listPadding;

  /// The [TextStyle] to use for `th` elements.
  final TextStyle? tableHead;

  /// The [TextStyle] to use for `td` elements.
  final TextStyle? tableBody;

  /// The [TextAlign] to use for `th` elements.
  final TextAlign? tableHeadAlign;

  /// The padding to use for `table` elements.
  final EdgeInsets? tablePadding;

  /// The [TableBorder] to use for `table` elements.
  final TableBorder? tableBorder;

  /// The [TableColumnWidth] to use for `th` and `td` elements.
  final TableColumnWidth? tableColumnWidth;

  /// The maximum width, in logical pixels, of each table column.
  ///
  /// When set, every column is sized by [tableColumnWidth] but capped at this
  /// width, so a column with long content wraps instead of growing past it.
  /// The table scrolls horizontally when the capped columns do not fit.
  ///
  /// The cap applies to content-sized widths such as [IntrinsicColumnWidth]
  /// and [FixedColumnWidth]; flexible widths ([FlexColumnWidth],
  /// [FractionColumnWidth]) already share the viewport and are left as-is.
  final double? tableMaxColumnWidth;

  /// The scrollbar thumbVisibility when the table is scrollable.
  final bool? tableScrollbarThumbVisibility;

  /// The padding to use for `th` and `td` elements.
  final EdgeInsets? tableCellsPadding;

  /// The decoration to use for `th` and `td` elements.
  final Decoration? tableCellsDecoration;

  /// The padding to use for `th` elements.
  ///
  /// If null, defaults to [tableCellsPadding].
  final EdgeInsets? tableHeadCellsPadding;

  /// The decoration to use for `th` elements.
  ///
  /// If null, defaults to [tableCellsDecoration].
  final Decoration? tableHeadCellsDecoration;

  /// The [TableCellVerticalAlignment] to use for `th` and `td` elements.
  final TableCellVerticalAlignment tableVerticalAlignment;

  /// The padding to use for `blockquote` elements.
  final EdgeInsets? blockquotePadding;

  /// The decoration to use behind `blockquote` elements.
  final Decoration? blockquoteDecoration;

  /// The padding to use for `pre` elements.
  final EdgeInsets? codeblockPadding;

  /// The decoration to use behind for `pre` elements.
  final Decoration? codeblockDecoration;

  /// The decoration to use for `hr` elements.
  final Decoration? horizontalRuleDecoration;

  /// The [WrapAlignment] to use for normal text. Defaults to start.
  final WrapAlignment textAlign;

  /// The [WrapAlignment] to use for h1 text. Defaults to start.
  final WrapAlignment h1Align;

  /// The [WrapAlignment] to use for h2 text. Defaults to start.
  final WrapAlignment h2Align;

  /// The [WrapAlignment] to use for h3 text. Defaults to start.
  final WrapAlignment h3Align;

  /// The [WrapAlignment] to use for h4 text. Defaults to start.
  final WrapAlignment h4Align;

  /// The [WrapAlignment] to use for h5 text. Defaults to start.
  final WrapAlignment h5Align;

  /// The [WrapAlignment] to use for h6 text. Defaults to start.
  final WrapAlignment h6Align;

  /// The [WrapAlignment] to use for an unordered list. Defaults to start.
  final WrapAlignment unorderedListAlign;

  /// The [WrapAlignment] to use for an ordered list. Defaults to start.
  final WrapAlignment orderedListAlign;

  /// The [WrapAlignment] to use for a blockquote. Defaults to start.
  final WrapAlignment blockquoteAlign;

  /// The [WrapAlignment] to use for a code block. Defaults to start.
  final WrapAlignment codeblockAlign;

  /// The text scaler to use in textual elements.
  final TextScaler? textScaler;

  /// The text scale factor to use in textual elements.
  ///
  /// This will be non-null only if the sheet was created with the deprecated
  /// [textScaleFactor] instead of [textScaler].
  @Deprecated('Use textScaler instead.')
  final double? textScaleFactor;

  /// Custom font feature tag for font which does not support `sups'
  /// feature to create superscript in footnotes.
  final String? superscriptFontFeatureTag;

  /// The strut style to use for text blocks.
  ///
  /// When non-null it replaces the [StrutStyle] the builder derives from each
  /// block's text style, giving control over the minimum line height (useful
  /// for mixed-language text). Its [StrutStyle.forceStrutHeight] is used as
  /// given, except for a block containing a [WidgetSpan], where it is relaxed
  /// to false so a taller inline widget is not clipped.
  ///
  /// Defaults to null, which keeps the derived strut.
  final StrutStyle? strutStyle;

  /// A [Map] from element name to the corresponding [TextStyle] object.
  Map<String, TextStyle?> get styles => Map<String, TextStyle?>.unmodifiable(_styles);
  final Map<String, TextStyle?> _styles;

  @override
  bool operator ==(Object other) => _equals(this, other);

  @override
  int get hashCode => _hashCode(this);
}
