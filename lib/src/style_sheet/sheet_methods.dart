part of '../style_sheet.dart';

/// Method bodies extracted from [MarkdownStyleSheet] so the class stays
/// under the 600-LOC ceiling. Behavior is identical; each takes the
/// receiver as its first argument.

MarkdownStyleSheet _copyWithImpl(
  MarkdownStyleSheet s, {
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
  assert(textScaler == null || textScaleFactor == null, 'copyWith cannot take both textScaler and textScaleFactor.');
  // If either of textScaler or textScaleFactor is non-null, pass null for the
  // other instead of the previous value, since only one is allowed.
  final TextScaler? newTextScaler = textScaler ?? (textScaleFactor == null ? s.textScaler : null);
  final double? nextTextScaleFactor = textScaleFactor ?? (textScaler == null ? s.textScaleFactor : null);
  return MarkdownStyleSheet(
    a: a ?? s.a,
    p: p ?? s.p,
    pPadding: pPadding ?? s.pPadding,
    code: code ?? s.code,
    h1: h1 ?? s.h1,
    h1Padding: h1Padding ?? s.h1Padding,
    h2: h2 ?? s.h2,
    h2Padding: h2Padding ?? s.h2Padding,
    h3: h3 ?? s.h3,
    h3Padding: h3Padding ?? s.h3Padding,
    h4: h4 ?? s.h4,
    h4Padding: h4Padding ?? s.h4Padding,
    h5: h5 ?? s.h5,
    h5Padding: h5Padding ?? s.h5Padding,
    h6: h6 ?? s.h6,
    h6Padding: h6Padding ?? s.h6Padding,
    em: em ?? s.em,
    strong: strong ?? s.strong,
    del: del ?? s.del,
    blockquote: blockquote ?? s.blockquote,
    img: img ?? s.img,
    checkbox: checkbox ?? s.checkbox,
    blockSpacing: blockSpacing ?? s.blockSpacing,
    blockSpacingByTag: blockSpacingByTag ?? s.blockSpacingByTag,
    listIndent: listIndent ?? s.listIndent,
    listBullet: listBullet ?? s.listBullet,
    listBulletPadding: listBulletPadding ?? s.listBulletPadding,
    listBulletTextAlign: listBulletTextAlign ?? s.listBulletTextAlign,
    listSpacing: listSpacing ?? s.listSpacing,
    listPadding: listPadding ?? s.listPadding,
    tableHead: tableHead ?? s.tableHead,
    tableBody: tableBody ?? s.tableBody,
    tableHeadAlign: tableHeadAlign ?? s.tableHeadAlign,
    tablePadding: tablePadding ?? s.tablePadding,
    tableBorder: tableBorder ?? s.tableBorder,
    tableColumnWidth: tableColumnWidth ?? s.tableColumnWidth,
    tableMaxColumnWidth: tableMaxColumnWidth ?? s.tableMaxColumnWidth,
    tableScrollbarThumbVisibility: tableScrollbarThumbVisibility ?? s.tableScrollbarThumbVisibility,
    tableCellsPadding: tableCellsPadding ?? s.tableCellsPadding,
    tableCellsDecoration: tableCellsDecoration ?? s.tableCellsDecoration,
    tableHeadCellsPadding: tableHeadCellsPadding ?? s.tableHeadCellsPadding,
    tableHeadCellsDecoration: tableHeadCellsDecoration ?? s.tableHeadCellsDecoration,
    tableVerticalAlignment: tableVerticalAlignment ?? s.tableVerticalAlignment,
    blockquotePadding: blockquotePadding ?? s.blockquotePadding,
    blockquoteDecoration: blockquoteDecoration ?? s.blockquoteDecoration,
    codeblockPadding: codeblockPadding ?? s.codeblockPadding,
    codeblockDecoration: codeblockDecoration ?? s.codeblockDecoration,
    horizontalRuleDecoration: horizontalRuleDecoration ?? s.horizontalRuleDecoration,
    textAlign: textAlign ?? s.textAlign,
    h1Align: h1Align ?? s.h1Align,
    h2Align: h2Align ?? s.h2Align,
    h3Align: h3Align ?? s.h3Align,
    h4Align: h4Align ?? s.h4Align,
    h5Align: h5Align ?? s.h5Align,
    h6Align: h6Align ?? s.h6Align,
    unorderedListAlign: unorderedListAlign ?? s.unorderedListAlign,
    orderedListAlign: orderedListAlign ?? s.orderedListAlign,
    blockquoteAlign: blockquoteAlign ?? s.blockquoteAlign,
    codeblockAlign: codeblockAlign ?? s.codeblockAlign,
    superscriptFontFeatureTag: superscriptFontFeatureTag ?? s.superscriptFontFeatureTag,
    strutStyle: strutStyle ?? s.strutStyle,
    textScaler: newTextScaler,
    textScaleFactor: nextTextScaleFactor,
  );
}

bool _equals(MarkdownStyleSheet s, Object other) {
  if (identical(s, other)) {
    return true;
  }
  if (other.runtimeType != MarkdownStyleSheet) {
    return false;
  }
  return other is MarkdownStyleSheet &&
      other.a == s.a &&
      other.p == s.p &&
      other.pPadding == s.pPadding &&
      other.code == s.code &&
      other.h1 == s.h1 &&
      other.h1Padding == s.h1Padding &&
      other.h2 == s.h2 &&
      other.h2Padding == s.h2Padding &&
      other.h3 == s.h3 &&
      other.h3Padding == s.h3Padding &&
      other.h4 == s.h4 &&
      other.h4Padding == s.h4Padding &&
      other.h5 == s.h5 &&
      other.h5Padding == s.h5Padding &&
      other.h6 == s.h6 &&
      other.h6Padding == s.h6Padding &&
      other.em == s.em &&
      other.strong == s.strong &&
      other.del == s.del &&
      other.blockquote == s.blockquote &&
      other.img == s.img &&
      other.checkbox == s.checkbox &&
      other.blockSpacing == s.blockSpacing &&
      _mapEquals(other.blockSpacingByTag, s.blockSpacingByTag) &&
      other.listIndent == s.listIndent &&
      other.listBullet == s.listBullet &&
      other.listBulletPadding == s.listBulletPadding &&
      other.listBulletTextAlign == s.listBulletTextAlign &&
      other.listSpacing == s.listSpacing &&
      other.listPadding == s.listPadding &&
      other.tableHead == s.tableHead &&
      other.tableBody == s.tableBody &&
      other.tableHeadAlign == s.tableHeadAlign &&
      other.tablePadding == s.tablePadding &&
      other.tableBorder == s.tableBorder &&
      other.tableColumnWidth == s.tableColumnWidth &&
      other.tableMaxColumnWidth == s.tableMaxColumnWidth &&
      other.tableScrollbarThumbVisibility == s.tableScrollbarThumbVisibility &&
      other.tableCellsPadding == s.tableCellsPadding &&
      other.tableCellsDecoration == s.tableCellsDecoration &&
      other.tableHeadCellsPadding == s.tableHeadCellsPadding &&
      other.tableHeadCellsDecoration == s.tableHeadCellsDecoration &&
      other.tableVerticalAlignment == s.tableVerticalAlignment &&
      other.blockquotePadding == s.blockquotePadding &&
      other.blockquoteDecoration == s.blockquoteDecoration &&
      other.codeblockPadding == s.codeblockPadding &&
      other.codeblockDecoration == s.codeblockDecoration &&
      other.horizontalRuleDecoration == s.horizontalRuleDecoration &&
      other.textAlign == s.textAlign &&
      other.h1Align == s.h1Align &&
      other.h2Align == s.h2Align &&
      other.h3Align == s.h3Align &&
      other.h4Align == s.h4Align &&
      other.h5Align == s.h5Align &&
      other.h6Align == s.h6Align &&
      other.unorderedListAlign == s.unorderedListAlign &&
      other.orderedListAlign == s.orderedListAlign &&
      other.blockquoteAlign == s.blockquoteAlign &&
      other.codeblockAlign == s.codeblockAlign &&
      other.superscriptFontFeatureTag == s.superscriptFontFeatureTag &&
      other.strutStyle == s.strutStyle &&
      other.textScaler == s.textScaler;
}

int _hashCode(MarkdownStyleSheet s) {
  return Object.hashAll(<Object?>[
    s.a,
    s.p,
    s.pPadding,
    s.code,
    s.h1,
    s.h1Padding,
    s.h2,
    s.h2Padding,
    s.h3,
    s.h3Padding,
    s.h4,
    s.h4Padding,
    s.h5,
    s.h5Padding,
    s.h6,
    s.h6Padding,
    s.em,
    s.strong,
    s.del,
    s.blockquote,
    s.img,
    s.checkbox,
    s.blockSpacing,
    _mapHash(s.blockSpacingByTag),
    s.listIndent,
    s.listBullet,
    s.listBulletPadding,
    s.listBulletTextAlign,
    s.listSpacing,
    s.listPadding,
    s.tableHead,
    s.tableBody,
    s.tableHeadAlign,
    s.tablePadding,
    s.tableBorder,
    s.tableColumnWidth,
    s.tableMaxColumnWidth,
    s.tableScrollbarThumbVisibility,
    s.tableCellsPadding,
    s.tableCellsDecoration,
    s.tableHeadCellsPadding,
    s.tableHeadCellsDecoration,
    s.tableVerticalAlignment,
    s.blockquotePadding,
    s.blockquoteDecoration,
    s.codeblockPadding,
    s.codeblockDecoration,
    s.horizontalRuleDecoration,
    s.textAlign,
    s.h1Align,
    s.h2Align,
    s.h3Align,
    s.h4Align,
    s.h5Align,
    s.h6Align,
    s.unorderedListAlign,
    s.orderedListAlign,
    s.blockquoteAlign,
    s.codeblockAlign,
    s.textScaler,
    s.superscriptFontFeatureTag,
    s.strutStyle,
  ]);
}

TextStyle? _mergeStyle(TextStyle? base, TextStyle? overlay) => base == null ? overlay : base.merge(overlay);

/// The body of [MarkdownStyleSheet.merge]: merges [other] into [sheet].
/// Extracted so the class stays under the repository's 600-LOC ceiling;
/// behavior is identical.
/// Returns a new text style that is a combination of this style and the given
/// [other] style.
MarkdownStyleSheet _mergeImpl(MarkdownStyleSheet sheet, MarkdownStyleSheet? other) {
  if (other == null) {
    return sheet;
  }
  return sheet.copyWith(
    a: _mergeStyle(sheet.a, other.a),
    p: _mergeStyle(sheet.p, other.p),
    pPadding: other.pPadding,
    code: _mergeStyle(sheet.code, other.code),
    h1: _mergeStyle(sheet.h1, other.h1),
    h1Padding: other.h1Padding,
    h2: _mergeStyle(sheet.h2, other.h2),
    h2Padding: other.h2Padding,
    h3: _mergeStyle(sheet.h3, other.h3),
    h3Padding: other.h3Padding,
    h4: _mergeStyle(sheet.h4, other.h4),
    h4Padding: other.h4Padding,
    h5: _mergeStyle(sheet.h5, other.h5),
    h5Padding: other.h5Padding,
    h6: _mergeStyle(sheet.h6, other.h6),
    h6Padding: other.h6Padding,
    em: _mergeStyle(sheet.em, other.em),
    strong: _mergeStyle(sheet.strong, other.strong),
    del: _mergeStyle(sheet.del, other.del),
    blockquote: _mergeStyle(sheet.blockquote, other.blockquote),
    img: _mergeStyle(sheet.img, other.img),
    checkbox: _mergeStyle(sheet.checkbox, other.checkbox),
    blockSpacing: other.blockSpacing,
    blockSpacingByTag: other.blockSpacingByTag,
    listIndent: other.listIndent,
    listBullet: _mergeStyle(sheet.listBullet, other.listBullet),
    listBulletPadding: other.listBulletPadding,
    listBulletTextAlign: other.listBulletTextAlign,
    listSpacing: other.listSpacing,
    listPadding: other.listPadding,
    tableHead: _mergeStyle(sheet.tableHead, other.tableHead),
    tableBody: _mergeStyle(sheet.tableBody, other.tableBody),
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
