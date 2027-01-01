part of '../builder.dart';

mixin _ElementBuildOps on _MarkdownBuilderBase {
  /// The column width used for every table cell.
  ///
  /// This is [MarkdownStyleSheet.tableColumnWidth], capped at
  /// [MarkdownStyleSheet.tableMaxColumnWidth] when that is set. A flexible
  /// column width already shares the viewport, so it is never capped.
  @override
  TableColumnWidth get _tableColumnWidth {
    final TableColumnWidth columnWidth = styleSheet.tableColumnWidth ?? const FlexColumnWidth();
    final double? maxColumnWidth = styleSheet.tableMaxColumnWidth;
    if (maxColumnWidth == null || columnWidth is FlexColumnWidth || columnWidth is FractionColumnWidth) {
      return columnWidth;
    }
    return MinColumnWidth(columnWidth, FixedColumnWidth(maxColumnWidth));
  }

  @override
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

  @override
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
      final GestureRecognizer recognizer = _linkHandlers.last;
      if (recognizer is TapGestureRecognizer) {
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(onTap: recognizer.onTap, child: child),
        );
      }
    }
    return child;
  }

  @override
  Widget _buildCheckbox(bool checked) {
    if (checkboxBuilder != null) {
      return checkboxBuilder!(checked);
    }
    return Padding(
      padding: styleSheet.listBulletPadding ?? EdgeInsets.zero,
      child: Icon(
        checked ? Icons.check_box : Icons.check_box_outline_blank,
        size: styleSheet.checkbox?.fontSize,
        color: styleSheet.checkbox?.color,
      ),
    );
  }

  @override
  Widget _buildBullet(String listTag) {
    final int index = _blocks.last.nextListIndex;
    final bool isUnordered = listTag == 'ul';

    if (bulletBuilder != null) {
      return Padding(
        padding: styleSheet.listBulletPadding ?? EdgeInsets.zero,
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
        padding: styleSheet.listBulletPadding ?? EdgeInsets.zero,
        child: ExcludeSemantics(
          child: Text('•', textAlign: styleSheet.listBulletTextAlign ?? TextAlign.center, style: styleSheet.listBullet),
        ),
      );
    }

    return Padding(
      padding: styleSheet.listBulletPadding ?? EdgeInsets.zero,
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

  @override
  Widget _buildTableCell(List<Widget?> children, {TextAlign? textAlign, bool isHeader = false}) {
    final EdgeInsets cellPadding = isHeader && styleSheet.tableHeadCellsPadding != null
        ? styleSheet.tableHeadCellsPadding!
        : styleSheet.tableCellsPadding ?? EdgeInsets.zero;

    final TextStyle cellStyle = isHeader && styleSheet.tableHead != null
        ? styleSheet.tableHead!
        : styleSheet.tableBody ?? const TextStyle();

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

  @override
  Widget _buildPadding(EdgeInsets padding, Widget child) {
    if (padding == EdgeInsets.zero) {
      return child;
    }

    return Padding(padding: padding, child: child);
  }
}
