part of '../style_sheet.dart';

/// Private helpers shared by [MarkdownStyleSheet]: the monospace font
/// fallback list and the order-independent map equality/hash.

const List<String> _monospaceFallback = <String>[
  'Menlo', // macOS, iOS
  'Consolas', // Windows
  'DejaVu Sans Mono', // Linux
  'Liberation Mono', // Linux
  'Courier New', // Windows, web
];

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
