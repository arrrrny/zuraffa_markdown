// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Generates the GitHub-style anchor id for a Markdown heading's plain text.
///
/// The text is lowercased, HTML tags and punctuation are dropped, and every
/// whitespace character becomes `-`, matching the ids GitHub assigns to
/// rendered headings: `## Developer Tools` becomes `developer-tools`.
///
/// The result is not unique on its own: a document with repeated headings
/// appends `-1`, `-2`, … to the later ids, as GitHub does. That deduplication
/// belongs to the document, not to this function.
String markdownAnchorId(String headingText) {
  final String lower = headingText.trim().toLowerCase();
  final String withoutTags = lower.replaceAll(_htmlTag, '');
  final String withoutPunctuation = withoutTags.replaceAll(_punctuation, '');
  return withoutPunctuation.replaceAll(_whitespace, '-');
}

final RegExp _htmlTag = RegExp(r'<[!/a-z].*?>', caseSensitive: false);

// The punctuation GitHub's slugger strips. Letters, digits, `-`, `_` and emoji
// survive; the `\u` ranges are the general punctuation and supplemental
// punctuation blocks.
final RegExp _punctuation = RegExp(r'''[\u2000-\u206F\u2E00-\u2E7F\\'!"#$%&()*+,./:;<=>?@\[\]^`{|}~]''');

final RegExp _whitespace = RegExp(r'\s');
