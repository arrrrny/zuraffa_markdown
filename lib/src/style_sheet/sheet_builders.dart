part of '../style_sheet.dart';

/// Builders implementing [MarkdownStyleSheet]'s factories and private
/// constructors, extracted so the class stays under the 600-LOC ceiling.

/// The shared body of [fromTheme] and [fromSdkTheme].
///
/// Both theme families declare their own [ThemeData] and [TextTheme], but the
/// leaf types are shared `dart:ui` types — [TextStyle], [Color], [TextAlign] —
/// so the mapping is expressed once here over those primitives instead of twice
/// over two incompatible theme types.
MarkdownStyleSheet _fromThemeParts({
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
    codeblockDecoration: BoxDecoration(color: cardColor ?? fallbackCardColor, borderRadius: BorderRadius.circular(2.0)),
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(width: 5.0, color: dividerColor)),
    ),
  );
}

/// The shared body of [fromCupertinoTheme] and [fromSdkCupertinoTheme].
///
/// Both Cupertino families expose a single [TextStyle] plus a [Brightness]; the
/// rest is arithmetic on shared `dart:ui` types, so it is expressed once here.
MarkdownStyleSheet _fromCupertinoParts({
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
      color: brightness == Brightness.dark ? CupertinoColors.systemGrey6.darkColor : CupertinoColors.systemGrey6.color,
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
      color: brightness == Brightness.dark ? CupertinoColors.systemGrey6.darkColor : CupertinoColors.systemGrey6.color,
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

/// The shared body of [largeFromTheme] and [largeFromSdkTheme].
MarkdownStyleSheet _largeFromThemeParts({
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
    codeblockDecoration: BoxDecoration(color: cardColor ?? fallbackCardColor, borderRadius: BorderRadius.circular(2.0)),
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(width: 5.0, color: dividerColor)),
    ),
  );
}

/// Implementation of [MarkdownStyleSheet.fromTheme]; body extracted so the
/// class stays under the 600-LOC ceiling. Behavior unchanged.
MarkdownStyleSheet _buildFromTheme(ThemeData theme) {
  return _fromThemeParts(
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

/// Implementation of [MarkdownStyleSheet.fromSdkTheme]; body extracted so the
/// class stays under the 600-LOC ceiling. Behavior unchanged.
MarkdownStyleSheet _buildFromSdkTheme(sdk.ThemeData theme) {
  return _fromThemeParts(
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

/// Implementation of [MarkdownStyleSheet.fromZfaTokens]; body extracted so the
/// class stays under the 600-LOC ceiling. Behavior unchanged.
MarkdownStyleSheet _buildFromZfaTokens(ZfaThemeTokens tokens) {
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

/// Implementation of [MarkdownStyleSheet.fromCupertinoTheme]; body extracted so the
/// class stays under the 600-LOC ceiling. Behavior unchanged.
MarkdownStyleSheet _buildFromCupertinoTheme(CupertinoThemeData theme) {
  return _fromCupertinoParts(
    textStyle: theme.textTheme.textStyle,
    brightness: theme.brightness,
    primaryColor: theme.primaryColor,
  );
}

/// Implementation of [MarkdownStyleSheet.fromSdkCupertinoTheme]; body extracted so the
/// class stays under the 600-LOC ceiling. Behavior unchanged.
MarkdownStyleSheet _buildFromSdkCupertinoTheme(sdk_cupertino.CupertinoThemeData theme) {
  return _fromCupertinoParts(
    textStyle: theme.textTheme.textStyle,
    brightness: theme.brightness,
    primaryColor: theme.primaryColor,
  );
}

/// Implementation of [MarkdownStyleSheet.largeFromTheme]; body extracted so the
/// class stays under the 600-LOC ceiling. Behavior unchanged.
MarkdownStyleSheet _buildLargeFromTheme(ThemeData theme) {
  return _largeFromThemeParts(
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

/// Implementation of [MarkdownStyleSheet.largeFromSdkTheme]; body extracted so the
/// class stays under the 600-LOC ceiling. Behavior unchanged.
MarkdownStyleSheet _buildLargeFromSdkTheme(sdk.ThemeData theme) {
  return _largeFromThemeParts(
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
