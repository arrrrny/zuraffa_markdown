// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:cupertino_ui/cupertino_ui.dart';
// The SDK Material library is deprecated as of Flutter 3.47, but applications that
// have not migrated to `material_ui` still insert its theme ancestor, so the
// package keeps reading it.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as sdk_cupertino;
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as sdk;
import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_ui/dynamic_ui.dart';

/// Monospace families to try when `monospace` is unavailable, in platform
/// order.
///
/// `monospace` is a generic family: Android, Linux (fontconfig) and the web
/// HTML renderer resolve it, but Windows and macOS ship no font by that name.
/// The CanvasKit renderer exposes no system font families at all, so this
/// chain only helps there when the app registers one of these families.
/// Without a fallback the code text silently renders in the body font at the
/// smaller code size (#29), so list the monospace family each platform
/// actually ships.
const List<String> _monospaceFallback = <String>[
  'Menlo', // macOS, iOS
  'Consolas', // Windows
  'DejaVu Sans Mono', // Linux
  'Liberation Mono', // Linux
  'Courier New', // Windows, web
];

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
  factory MarkdownStyleSheet.fromTheme(ThemeData theme) {
    return MarkdownStyleSheet._fromThemeParts(
      bodyMedium: theme.textTheme.bodyMedium,
      headlineSmall: theme.textTheme.headlineSmall,
      titleLarge: theme.textTheme.titleLarge,
      titleMedium: theme.textTheme.titleMedium,
      bodyLarge: theme.textTheme.bodyLarge,
      cardColor: theme.cardTheme.color,
      fallbackCardColor: theme.cardColor,
      dividerColor: theme.dividerColor,
      primaryColor: theme.primaryColor,
      colorSchemePrimary: theme.colorScheme.primary,
    );
  }

  /// Creates a [MarkdownStyleSheet] from the [TextStyle]s in the provided
  /// [sdk.ThemeData].
  ///
  /// An application that still uses the SDK's `MaterialApp` inserts the SDK's own
  /// theme ancestor, which `material_ui`'s `Theme.of` cannot see. Without this
  /// factory such an application would silently fall back to `material_ui`'s
  /// built-in default theme and lose its own colours and typography.
  factory MarkdownStyleSheet.fromSdkTheme(sdk.ThemeData theme) {
    return MarkdownStyleSheet._fromThemeParts(
      bodyMedium: theme.textTheme.bodyMedium,
      headlineSmall: theme.textTheme.headlineSmall,
      titleLarge: theme.textTheme.titleLarge,
      titleMedium: theme.textTheme.titleMedium,
      bodyLarge: theme.textTheme.bodyLarge,
      cardColor: theme.cardTheme.color,
      fallbackCardColor: theme.cardColor,
      dividerColor: theme.dividerColor,
      primaryColor: theme.primaryColor,
      colorSchemePrimary: theme.colorScheme.primary,
    );
  }

  /// The shared body of [fromTheme] and [fromSdkTheme].
  ///
  /// Both theme families declare their own [ThemeData] and [TextTheme], but the
  /// leaf types are shared `dart:ui` types — [TextStyle], [Color], [TextAlign] —
  /// so the mapping is expressed once here over those primitives instead of twice
  /// over two incompatible theme types.
  factory MarkdownStyleSheet._fromThemeParts({
    required TextStyle? bodyMedium,
    required TextStyle? headlineSmall,
    required TextStyle? titleLarge,
    required TextStyle? titleMedium,
    required TextStyle? bodyLarge,
    required Color? cardColor,
    required Color? fallbackCardColor,
    required Color dividerColor,
    required Color primaryColor,
    required Color colorSchemePrimary,
  }) {
    assert(bodyMedium?.fontSize != null);
    final body = bodyMedium!;
    return MarkdownStyleSheet(
      a: const TextStyle(color: Colors.blue),
      p: body,
      pPadding: EdgeInsets.zero,
      code: body.copyWith(
        backgroundColor: cardColor,
        fontFamily: 'monospace',
        fontFamilyFallback: _monospaceFallback,
        fontSize: body.fontSize! * 0.85,
      ),
      h1: headlineSmall,
      h1Padding: EdgeInsets.zero,
      h2: titleLarge,
      h2Padding: EdgeInsets.zero,
      h3: titleMedium,
      h3Padding: EdgeInsets.zero,
      h4: bodyLarge,
      h4Padding: EdgeInsets.zero,
      h5: bodyLarge,
      h5Padding: EdgeInsets.zero,
      h6: bodyLarge,
      h6Padding: EdgeInsets.zero,
      em: const TextStyle(fontStyle: FontStyle.italic),
      strong: const TextStyle(fontWeight: FontWeight.bold),
      del: const TextStyle(decoration: TextDecoration.lineThrough),
      blockquote: body,
      img: body,
      checkbox: body.copyWith(color: primaryColor),
      blockSpacing: 8.0,
      listIndent: 24.0,
      listBullet: body,
      listBulletPadding: const EdgeInsets.only(right: 4),
      tableHead: const TextStyle(fontWeight: FontWeight.w600),
      tableBody: body,
      tableHeadAlign: TextAlign.center,
      tablePadding: const EdgeInsets.only(bottom: 4.0),
      tableBorder: TableBorder.all(color: dividerColor),
      tableColumnWidth: const FlexColumnWidth(),
      tableCellsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      tableCellsDecoration: const BoxDecoration(),
      blockquotePadding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: colorSchemePrimary, width: 3)),
      ),
      codeblockPadding: const EdgeInsets.all(8.0),
      codeblockDecoration: BoxDecoration(
        color: cardColor ?? fallbackCardColor,
        borderRadius: BorderRadius.circular(2.0),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(width: 5.0, color: dividerColor)),
      ),
    );
  }

  /// Creates a [MarkdownStyleSheet] from a v8 semantic token set.
  ///
  /// The v8 UI layer never carries a raw color in an AST style: it names a
  /// semantic token and resolves it against [ZfaThemeTokens] at render time.
  /// This factory is the Markdown renderer's side of that contract - every
  /// text style, color and spacing step is looked up by its semantic name,
  /// with the same defaults [fromTheme] uses when a token is absent.
  factory MarkdownStyleSheet.fromZfaTokens(ZfaThemeTokens tokens) {
    const TextStyle defaultBody = TextStyle(fontSize: 14);
    final TextStyle body = tokens.typography['text.body'] ?? defaultBody;
    TextStyle text(String name) => tokens.typography[name] ?? body;

    const Color defaultAccent = Color(0xFF1E88E5);
    const Color defaultSurfaceMuted = Color(0x00000000);
    const Color defaultBorder = Color(0xFFE0E0E0);
    final Color accent = tokens.colors['accent.primary'] ?? defaultAccent;
    final Color surfaceMuted = tokens.colors['surface.muted'] ?? defaultSurfaceMuted;
    final Color border = tokens.colors['border.default'] ?? defaultBorder;

    final double blockSpacing = tokens.spacing.sm ?? 8;
    final double listIndent = tokens.spacing.lg ?? 24;
    final double gap = tokens.spacing.xs ?? 4;
    final double inset = tokens.spacing.md ?? 16;

    return MarkdownStyleSheet(
      a: body.copyWith(color: accent, decoration: TextDecoration.underline),
      p: body,
      pPadding: EdgeInsets.zero,
      code: body.copyWith(
        backgroundColor: surfaceMuted,
        fontFamily: 'monospace',
        fontFamilyFallback: _monospaceFallback,
        fontSize: (body.fontSize ?? 14) * 0.85,
      ),
      h1: text('text.headlineLarge'),
      h1Padding: EdgeInsets.zero,
      h2: text('text.title'),
      h2Padding: EdgeInsets.zero,
      h3: text('text.subtitle'),
      h3Padding: EdgeInsets.zero,
      h4: text('text.section'),
      h4Padding: EdgeInsets.zero,
      h5: text('text.section'),
      h5Padding: EdgeInsets.zero,
      h6: text('text.section'),
      h6Padding: EdgeInsets.zero,
      em: const TextStyle(fontStyle: FontStyle.italic),
      strong: const TextStyle(fontWeight: FontWeight.bold),
      del: const TextStyle(decoration: TextDecoration.lineThrough),
      blockquote: text('text.blockquote'),
      img: body,
      checkbox: body.copyWith(color: accent),
      blockSpacing: blockSpacing,
      listIndent: listIndent,
      listBullet: text('text.list'),
      listBulletPadding: EdgeInsets.only(right: gap),
      tableHead: text('text.table').copyWith(fontWeight: FontWeight.w600),
      tableBody: text('text.table'),
      tableHeadAlign: TextAlign.center,
      tablePadding: EdgeInsets.only(bottom: gap),
      tableBorder: TableBorder.all(color: border),
      tableColumnWidth: const FlexColumnWidth(),
      tableCellsPadding: EdgeInsets.symmetric(horizontal: inset, vertical: blockSpacing),
      tableCellsDecoration: const BoxDecoration(),
      blockquotePadding: EdgeInsets.fromLTRB(inset, gap, 0, gap),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      codeblockPadding: EdgeInsets.all(blockSpacing),
      codeblockDecoration: BoxDecoration(color: surfaceMuted, borderRadius: BorderRadius.circular(gap)),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: border)),
      ),
    );
  }

  /// Creates a [MarkdownStyleSheet] from the [TextStyle]s in the provided [CupertinoThemeData].
  factory MarkdownStyleSheet.fromCupertinoTheme(CupertinoThemeData theme) {
    return MarkdownStyleSheet._fromCupertinoParts(
      textStyle: theme.textTheme.textStyle,
      brightness: theme.brightness,
      primaryColor: theme.primaryColor,
    );
  }

  /// Creates a [MarkdownStyleSheet] from the provided SDK [CupertinoThemeData].
  ///
  /// The SDK-Cupertino counterpart of [fromCupertinoTheme], for applications
  /// still on the SDK's `CupertinoApp` — see [fromSdkTheme].
  factory MarkdownStyleSheet.fromSdkCupertinoTheme(sdk_cupertino.CupertinoThemeData theme) {
    return MarkdownStyleSheet._fromCupertinoParts(
      textStyle: theme.textTheme.textStyle,
      brightness: theme.brightness,
      primaryColor: theme.primaryColor,
    );
  }

  /// The shared body of [fromCupertinoTheme] and [fromSdkCupertinoTheme].
  ///
  /// Both Cupertino families expose a single [TextStyle] plus a [Brightness]; the
  /// rest is arithmetic on shared `dart:ui` types, so it is expressed once here.
  factory MarkdownStyleSheet._fromCupertinoParts({
    required TextStyle textStyle,
    required Brightness? brightness,
    required Color primaryColor,
  }) {
    assert(textStyle.fontSize != null);
    return MarkdownStyleSheet(
      a: textStyle.copyWith(
        color: brightness == Brightness.dark ? CupertinoColors.link.darkColor : CupertinoColors.link.color,
      ),
      p: textStyle,
      pPadding: EdgeInsets.zero,
      code: textStyle.copyWith(
        fontFamily: 'monospace',
        fontFamilyFallback: _monospaceFallback,
        fontSize: textStyle.fontSize! * 0.85,
      ),
      h1: textStyle.copyWith(fontWeight: FontWeight.w500, fontSize: textStyle.fontSize! + 10),
      h1Padding: EdgeInsets.zero,
      h2: textStyle.copyWith(fontWeight: FontWeight.w500, fontSize: textStyle.fontSize! + 8),
      h2Padding: EdgeInsets.zero,
      h3: textStyle.copyWith(fontWeight: FontWeight.w500, fontSize: textStyle.fontSize! + 6),
      h3Padding: EdgeInsets.zero,
      h4: textStyle.copyWith(fontWeight: FontWeight.w500, fontSize: textStyle.fontSize! + 4),
      h4Padding: EdgeInsets.zero,
      h5: textStyle.copyWith(fontWeight: FontWeight.w500, fontSize: textStyle.fontSize! + 2),
      h5Padding: EdgeInsets.zero,
      h6: textStyle.copyWith(fontWeight: FontWeight.w500),
      h6Padding: EdgeInsets.zero,
      em: textStyle.copyWith(fontStyle: FontStyle.italic),
      strong: textStyle.copyWith(fontWeight: FontWeight.bold),
      del: textStyle.copyWith(decoration: TextDecoration.lineThrough),
      blockquote: textStyle,
      img: textStyle,
      checkbox: textStyle.copyWith(color: primaryColor),
      blockSpacing: 8,
      listIndent: 24,
      listBullet: textStyle,
      listBulletPadding: const EdgeInsets.only(right: 4),
      tableHead: textStyle.copyWith(fontWeight: FontWeight.w600),
      tableBody: textStyle,
      tableHeadAlign: TextAlign.center,
      tablePadding: const EdgeInsets.only(bottom: 8),
      tableBorder: TableBorder.all(color: CupertinoColors.separator, width: 0),
      tableColumnWidth: const FlexColumnWidth(),
      tableCellsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      tableCellsDecoration: BoxDecoration(
        color: brightness == Brightness.dark
            ? CupertinoColors.systemGrey6.darkColor
            : CupertinoColors.systemGrey6.color,
      ),
      blockquotePadding: const EdgeInsets.only(left: 16),
      blockquoteDecoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: brightness == Brightness.dark
                ? CupertinoColors.systemGrey4.darkColor
                : CupertinoColors.systemGrey4.color,
            width: 4,
          ),
        ),
      ),
      codeblockPadding: const EdgeInsets.all(8),
      codeblockDecoration: BoxDecoration(
        color: brightness == Brightness.dark
            ? CupertinoColors.systemGrey6.darkColor
            : CupertinoColors.systemGrey6.color,
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: brightness == Brightness.dark
                ? CupertinoColors.systemGrey4.darkColor
                : CupertinoColors.systemGrey4.color,
          ),
        ),
      ),
    );
  }

  /// Creates a [MarkdownStyle] from the [TextStyle]s in the provided [ThemeData].
  ///
  /// This constructor uses larger fonts for the headings than in
  /// [MarkdownStyle.fromTheme].
  factory MarkdownStyleSheet.largeFromTheme(ThemeData theme) {
    return MarkdownStyleSheet._largeFromThemeParts(
      bodyMedium: theme.textTheme.bodyMedium,
      headlineSmall: theme.textTheme.headlineSmall,
      titleLarge: theme.textTheme.titleLarge,
      titleMedium: theme.textTheme.titleMedium,
      bodyLarge: theme.textTheme.bodyLarge,
      displayMedium: theme.textTheme.displayMedium,
      displaySmall: theme.textTheme.displaySmall,
      headlineMedium: theme.textTheme.headlineMedium,
      cardColor: theme.cardTheme.color,
      fallbackCardColor: theme.cardColor,
      dividerColor: theme.dividerColor,
      primaryColor: theme.primaryColor,
      colorSchemePrimary: theme.colorScheme.primary,
    );
  }

  /// Creates a [MarkdownStyleSheet] from the [TextStyle]s in the provided
  /// [sdk.ThemeData], with the larger heading fonts of [largeFromTheme].
  ///
  /// The SDK-theme counterpart of [largeFromTheme], for applications still on the
  /// SDK's `MaterialApp` — see [fromSdkTheme].
  factory MarkdownStyleSheet.largeFromSdkTheme(sdk.ThemeData theme) {
    return MarkdownStyleSheet._largeFromThemeParts(
      bodyMedium: theme.textTheme.bodyMedium,
      headlineSmall: theme.textTheme.headlineSmall,
      titleLarge: theme.textTheme.titleLarge,
      titleMedium: theme.textTheme.titleMedium,
      bodyLarge: theme.textTheme.bodyLarge,
      displayMedium: theme.textTheme.displayMedium,
      displaySmall: theme.textTheme.displaySmall,
      headlineMedium: theme.textTheme.headlineMedium,
      cardColor: theme.cardTheme.color,
      fallbackCardColor: theme.cardColor,
      dividerColor: theme.dividerColor,
      primaryColor: theme.primaryColor,
      colorSchemePrimary: theme.colorScheme.primary,
    );
  }

  /// The shared body of [largeFromTheme] and [largeFromSdkTheme].
  factory MarkdownStyleSheet._largeFromThemeParts({
    required TextStyle? bodyMedium,
    required TextStyle? headlineSmall,
    required TextStyle? titleLarge,
    required TextStyle? titleMedium,
    required TextStyle? bodyLarge,
    required TextStyle? displayMedium,
    required TextStyle? displaySmall,
    required TextStyle? headlineMedium,
    required Color? cardColor,
    required Color? fallbackCardColor,
    required Color dividerColor,
    required Color primaryColor,
    required Color colorSchemePrimary,
  }) {
    assert(bodyMedium?.fontSize != null);
    final body = bodyMedium!;
    return MarkdownStyleSheet(
      a: const TextStyle(color: Colors.blue),
      p: body,
      pPadding: EdgeInsets.zero,
      code: body.copyWith(
        backgroundColor: cardColor,
        fontFamily: 'monospace',
        fontFamilyFallback: _monospaceFallback,
        fontSize: body.fontSize! * 0.85,
      ),
      h1: displayMedium,
      h1Padding: EdgeInsets.zero,
      h2: displaySmall,
      h2Padding: EdgeInsets.zero,
      h3: headlineMedium,
      h3Padding: EdgeInsets.zero,
      h4: headlineSmall,
      h4Padding: EdgeInsets.zero,
      h5: titleLarge,
      h5Padding: EdgeInsets.zero,
      h6: titleMedium,
      h6Padding: EdgeInsets.zero,
      em: const TextStyle(fontStyle: FontStyle.italic),
      strong: const TextStyle(fontWeight: FontWeight.bold),
      del: const TextStyle(decoration: TextDecoration.lineThrough),
      blockquote: body,
      img: body,
      checkbox: body.copyWith(color: primaryColor),
      blockSpacing: 8.0,
      listIndent: 24.0,
      listBullet: body,
      listBulletPadding: const EdgeInsets.only(right: 4),
      tableHead: const TextStyle(fontWeight: FontWeight.w600),
      tableBody: body,
      tableHeadAlign: TextAlign.center,
      tablePadding: const EdgeInsets.only(bottom: 4.0),
      tableBorder: TableBorder.all(color: dividerColor),
      tableColumnWidth: const FlexColumnWidth(),
      tableCellsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      tableCellsDecoration: const BoxDecoration(),
      blockquotePadding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: colorSchemePrimary, width: 3)),
      ),
      codeblockPadding: const EdgeInsets.all(8.0),
      codeblockDecoration: BoxDecoration(
        color: cardColor ?? fallbackCardColor,
        borderRadius: BorderRadius.circular(2.0),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(width: 5.0, color: dividerColor)),
      ),
    );
  }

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
  }) {
    assert(
      textScaler == null || textScaleFactor == null,
      'textScaleFactor is deprecated and cannot be specified when textScaler is specified.',
    );
    // If either of textScaler or textScaleFactor is non-null, pass null for the
    // other instead of the previous value, since only one is allowed.
    final TextScaler? newTextScaler = textScaler ?? (textScaleFactor == null ? this.textScaler : null);
    final double? nextTextScaleFactor = textScaleFactor ?? (textScaler == null ? this.textScaleFactor : null);
    return MarkdownStyleSheet(
      a: a ?? this.a,
      p: p ?? this.p,
      pPadding: pPadding ?? this.pPadding,
      code: code ?? this.code,
      h1: h1 ?? this.h1,
      h1Padding: h1Padding ?? this.h1Padding,
      h2: h2 ?? this.h2,
      h2Padding: h2Padding ?? this.h2Padding,
      h3: h3 ?? this.h3,
      h3Padding: h3Padding ?? this.h3Padding,
      h4: h4 ?? this.h4,
      h4Padding: h4Padding ?? this.h4Padding,
      h5: h5 ?? this.h5,
      h5Padding: h5Padding ?? this.h5Padding,
      h6: h6 ?? this.h6,
      h6Padding: h6Padding ?? this.h6Padding,
      em: em ?? this.em,
      strong: strong ?? this.strong,
      del: del ?? this.del,
      blockquote: blockquote ?? this.blockquote,
      img: img ?? this.img,
      checkbox: checkbox ?? this.checkbox,
      blockSpacing: blockSpacing ?? this.blockSpacing,
      blockSpacingByTag: blockSpacingByTag ?? this.blockSpacingByTag,
      listIndent: listIndent ?? this.listIndent,
      listBullet: listBullet ?? this.listBullet,
      listBulletPadding: listBulletPadding ?? this.listBulletPadding,
      listBulletTextAlign: listBulletTextAlign ?? this.listBulletTextAlign,
      listSpacing: listSpacing ?? this.listSpacing,
      listPadding: listPadding ?? this.listPadding,
      tableHead: tableHead ?? this.tableHead,
      tableBody: tableBody ?? this.tableBody,
      tableHeadAlign: tableHeadAlign ?? this.tableHeadAlign,
      tablePadding: tablePadding ?? this.tablePadding,
      tableBorder: tableBorder ?? this.tableBorder,
      tableColumnWidth: tableColumnWidth ?? this.tableColumnWidth,
      tableMaxColumnWidth: tableMaxColumnWidth ?? this.tableMaxColumnWidth,
      tableScrollbarThumbVisibility: tableScrollbarThumbVisibility,
      tableCellsPadding: tableCellsPadding ?? this.tableCellsPadding,
      tableCellsDecoration: tableCellsDecoration ?? this.tableCellsDecoration,
      tableHeadCellsPadding: tableHeadCellsPadding ?? this.tableHeadCellsPadding,
      tableHeadCellsDecoration: tableHeadCellsDecoration ?? this.tableHeadCellsDecoration,
      tableVerticalAlignment: tableVerticalAlignment ?? this.tableVerticalAlignment,
      blockquotePadding: blockquotePadding ?? this.blockquotePadding,
      blockquoteDecoration: blockquoteDecoration ?? this.blockquoteDecoration,
      codeblockPadding: codeblockPadding ?? this.codeblockPadding,
      codeblockDecoration: codeblockDecoration ?? this.codeblockDecoration,
      horizontalRuleDecoration: horizontalRuleDecoration ?? this.horizontalRuleDecoration,
      textAlign: textAlign ?? this.textAlign,
      h1Align: h1Align ?? this.h1Align,
      h2Align: h2Align ?? this.h2Align,
      h3Align: h3Align ?? this.h3Align,
      h4Align: h4Align ?? this.h4Align,
      h5Align: h5Align ?? this.h5Align,
      h6Align: h6Align ?? this.h6Align,
      unorderedListAlign: unorderedListAlign ?? this.unorderedListAlign,
      orderedListAlign: orderedListAlign ?? this.orderedListAlign,
      blockquoteAlign: blockquoteAlign ?? this.blockquoteAlign,
      codeblockAlign: codeblockAlign ?? this.codeblockAlign,
      superscriptFontFeatureTag: superscriptFontFeatureTag ?? this.superscriptFontFeatureTag,
      strutStyle: strutStyle ?? this.strutStyle,
      textScaler: newTextScaler,
      textScaleFactor: nextTextScaleFactor,
    );
  }

  /// Returns a new text style that is a combination of this style and the given
  /// [other] style.
  MarkdownStyleSheet merge(MarkdownStyleSheet? other) {
    if (other == null) {
      return this;
    }
    return copyWith(
      a: a!.merge(other.a),
      p: p!.merge(other.p),
      pPadding: other.pPadding,
      code: code!.merge(other.code),
      h1: h1!.merge(other.h1),
      h1Padding: other.h1Padding,
      h2: h2!.merge(other.h2),
      h2Padding: other.h2Padding,
      h3: h3!.merge(other.h3),
      h3Padding: other.h3Padding,
      h4: h4!.merge(other.h4),
      h4Padding: other.h4Padding,
      h5: h5!.merge(other.h5),
      h5Padding: other.h5Padding,
      h6: h6!.merge(other.h6),
      h6Padding: other.h6Padding,
      em: em!.merge(other.em),
      strong: strong!.merge(other.strong),
      del: del!.merge(other.del),
      blockquote: blockquote!.merge(other.blockquote),
      img: img!.merge(other.img),
      checkbox: checkbox!.merge(other.checkbox),
      blockSpacing: other.blockSpacing,
      blockSpacingByTag: other.blockSpacingByTag,
      listIndent: other.listIndent,
      listBullet: listBullet!.merge(other.listBullet),
      listBulletPadding: other.listBulletPadding,
      listBulletTextAlign: other.listBulletTextAlign,
      listSpacing: other.listSpacing,
      listPadding: other.listPadding,
      tableHead: tableHead!.merge(other.tableHead),
      tableBody: tableBody!.merge(other.tableBody),
      tableHeadAlign: other.tableHeadAlign,
      tablePadding: other.tablePadding,
      tableBorder: other.tableBorder,
      tableColumnWidth: other.tableColumnWidth,
      tableMaxColumnWidth: other.tableMaxColumnWidth,
      tableScrollbarThumbVisibility: other.tableScrollbarThumbVisibility,
      tableCellsPadding: other.tableCellsPadding,
      tableCellsDecoration: other.tableCellsDecoration,
      tableHeadCellsPadding: other.tableHeadCellsPadding,
      tableHeadCellsDecoration: other.tableHeadCellsDecoration,
      tableVerticalAlignment: other.tableVerticalAlignment,
      blockquotePadding: other.blockquotePadding,
      blockquoteDecoration: other.blockquoteDecoration,
      codeblockPadding: other.codeblockPadding,
      codeblockDecoration: other.codeblockDecoration,
      horizontalRuleDecoration: other.horizontalRuleDecoration,
      textAlign: other.textAlign,
      h1Align: other.h1Align,
      h2Align: other.h2Align,
      h3Align: other.h3Align,
      h4Align: other.h4Align,
      h5Align: other.h5Align,
      h6Align: other.h6Align,
      unorderedListAlign: other.unorderedListAlign,
      orderedListAlign: other.orderedListAlign,
      blockquoteAlign: other.blockquoteAlign,
      codeblockAlign: other.codeblockAlign,
      textScaleFactor: other.textScaleFactor,
      superscriptFontFeatureTag: other.superscriptFontFeatureTag,
      strutStyle: other.strutStyle,
      // Only one of textScaler and textScaleFactor can be passed. If
      // other.textScaleFactor is non-null, then the sheet was created with a
      // textScaleFactor and the textScaler was derived from that, so should be
      // ignored so that the textScaleFactor continues to be set.
      textScaler: other.textScaleFactor == null ? other.textScaler : null,
    );
  }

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
  Map<String, TextStyle?> get styles => _styles;
  Map<String, TextStyle?> _styles;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other.runtimeType != MarkdownStyleSheet) {
      return false;
    }
    return other is MarkdownStyleSheet &&
        other.a == a &&
        other.p == p &&
        other.pPadding == pPadding &&
        other.code == code &&
        other.h1 == h1 &&
        other.h1Padding == h1Padding &&
        other.h2 == h2 &&
        other.h2Padding == h2Padding &&
        other.h3 == h3 &&
        other.h3Padding == h3Padding &&
        other.h4 == h4 &&
        other.h4Padding == h4Padding &&
        other.h5 == h5 &&
        other.h5Padding == h5Padding &&
        other.h6 == h6 &&
        other.h6Padding == h6Padding &&
        other.em == em &&
        other.strong == strong &&
        other.del == del &&
        other.blockquote == blockquote &&
        other.img == img &&
        other.checkbox == checkbox &&
        other.blockSpacing == blockSpacing &&
        _mapEquals(other.blockSpacingByTag, blockSpacingByTag) &&
        other.listIndent == listIndent &&
        other.listBullet == listBullet &&
        other.listBulletPadding == listBulletPadding &&
        other.listBulletTextAlign == listBulletTextAlign &&
        other.listSpacing == listSpacing &&
        other.listPadding == listPadding &&
        other.tableHead == tableHead &&
        other.tableBody == tableBody &&
        other.tableHeadAlign == tableHeadAlign &&
        other.tablePadding == tablePadding &&
        other.tableBorder == tableBorder &&
        other.tableColumnWidth == tableColumnWidth &&
        other.tableMaxColumnWidth == tableMaxColumnWidth &&
        other.tableCellsPadding == tableCellsPadding &&
        other.tableCellsDecoration == tableCellsDecoration &&
        other.tableHeadCellsPadding == tableHeadCellsPadding &&
        other.tableHeadCellsDecoration == tableHeadCellsDecoration &&
        other.tableVerticalAlignment == tableVerticalAlignment &&
        other.blockquotePadding == blockquotePadding &&
        other.blockquoteDecoration == blockquoteDecoration &&
        other.codeblockPadding == codeblockPadding &&
        other.codeblockDecoration == codeblockDecoration &&
        other.horizontalRuleDecoration == horizontalRuleDecoration &&
        other.textAlign == textAlign &&
        other.h1Align == h1Align &&
        other.h2Align == h2Align &&
        other.h3Align == h3Align &&
        other.h4Align == h4Align &&
        other.h5Align == h5Align &&
        other.h6Align == h6Align &&
        other.unorderedListAlign == unorderedListAlign &&
        other.orderedListAlign == orderedListAlign &&
        other.blockquoteAlign == blockquoteAlign &&
        other.codeblockAlign == codeblockAlign &&
        other.superscriptFontFeatureTag == superscriptFontFeatureTag &&
        other.strutStyle == strutStyle &&
        other.textScaler == textScaler;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode {
    return Object.hashAll(<Object?>[
      a,
      p,
      pPadding,
      code,
      h1,
      h1Padding,
      h2,
      h2Padding,
      h3,
      h3Padding,
      h4,
      h4Padding,
      h5,
      h5Padding,
      h6,
      h6Padding,
      em,
      strong,
      del,
      blockquote,
      img,
      checkbox,
      blockSpacing,
      _mapHash(blockSpacingByTag),
      listIndent,
      listBullet,
      listBulletPadding,
      listBulletTextAlign,
      listSpacing,
      listPadding,
      tableHead,
      tableBody,
      tableHeadAlign,
      tablePadding,
      tableBorder,
      tableColumnWidth,
      tableMaxColumnWidth,
      tableCellsPadding,
      tableCellsDecoration,
      tableHeadCellsPadding,
      tableHeadCellsDecoration,
      tableVerticalAlignment,
      blockquotePadding,
      blockquoteDecoration,
      codeblockPadding,
      codeblockDecoration,
      horizontalRuleDecoration,
      textAlign,
      h1Align,
      h2Align,
      h3Align,
      h4Align,
      h5Align,
      h6Align,
      unorderedListAlign,
      orderedListAlign,
      blockquoteAlign,
      codeblockAlign,
      textScaler,
      textScaleFactor,
      superscriptFontFeatureTag,
      strutStyle,
    ]);
  }
}

/// Value equality for the per-tag spacing map ([Map] `==` is identity).
bool _mapEquals(Map<String, double>? a, Map<String, double>? b) {
  if (identical(a, b)) {
    return true;
  }
  if (a == null || b == null || a.length != b.length) {
    return false;
  }
  for (final MapEntry<String, double> entry in a.entries) {
    if (b[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

/// Order-independent hash matching [_mapEquals].
int _mapHash(Map<String, double>? map) {
  if (map == null) {
    return 0;
  }
  return Object.hashAllUnordered(map.entries.map((MapEntry<String, double> e) => Object.hash(e.key, e.value)));
}
