part of '../builder.dart';

/// Top-level helpers extracted from builder.dart.

const List<String> _kHeadingTags = <String>['h1', 'h2', 'h3', 'h4', 'h5', 'h6'];

/// Whether a table using [columnWidth] must scroll horizontally.
///
/// Content-sized columns can grow past the viewport. A composite width
/// scrolls only when every part is content-sized: a width with any flex
/// part shares the viewport instead.
bool _tableNeedsHorizontalScroll(TableColumnWidth columnWidth) {
  if (columnWidth is FixedColumnWidth || columnWidth is IntrinsicColumnWidth) {
    return true;
  }
  if (columnWidth is MinColumnWidth) {
    return _tableNeedsHorizontalScroll(columnWidth.a) && _tableNeedsHorizontalScroll(columnWidth.b);
  }
  if (columnWidth is MaxColumnWidth) {
    return _tableNeedsHorizontalScroll(columnWidth.a) && _tableNeedsHorizontalScroll(columnWidth.b);
  }
  return false;
}

/// Whether [uri] points at a video file, judged by its path extension.
bool _isVideoUri(Uri uri) {
  final String path = uri.path.toLowerCase();
  final int dot = path.lastIndexOf('.');
  return dot >= 0 && MarkdownBuilder.videoExtensions.contains(path.substring(dot + 1));
}
