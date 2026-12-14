// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/painting.dart';

import 'widget.dart';

/// A single token rule for [PatternSyntaxHighlighter].
///
/// [pattern] is matched against the source of a code block and every match is
/// painted with [style].
class SyntaxHighlightRule {
  /// Creates a rule that paints matches of [pattern] with [style].
  const SyntaxHighlightRule({required this.pattern, required this.style});

  /// The pattern that selects the text this rule paints.
  ///
  /// Usually a [RegExp]; any [Pattern] works.
  final Pattern pattern;

  /// The style painted over the matched text.
  ///
  /// It is merged over [PatternSyntaxHighlighter.baseStyle] when that is set,
  /// so a rule only needs to carry what it changes (for example a color).
  final TextStyle style;
}

/// A [SyntaxHighlighter] that paints the matches of ordered [rules].
///
/// Rules are tried in list order. A match that overlaps text an earlier rule
/// already claimed is dropped, so put the most specific rules first — for
/// example strings and comments before keywords:
///
/// ```dart
/// MarkdownBody(
///   data: source,
///   syntaxHighlighter: PatternSyntaxHighlighter(
///     baseStyle: const TextStyle(fontFamily: 'monospace'),
///     rules: <SyntaxHighlightRule>[
///       SyntaxHighlightRule(pattern: RegExp(r'//.*'), style: const TextStyle(color: Colors.green)),
///       SyntaxHighlightRule(pattern: RegExp(r"'[^']*'"), style: const TextStyle(color: Colors.orange)),
///       SyntaxHighlightRule(pattern: RegExp(r'\b(void|final|class)\b'), style: const TextStyle(color: Colors.blue)),
///     ],
///   ),
/// )
/// ```
///
/// The text of the code block is preserved exactly: every character of the
/// source appears once, in order, in the returned span.
class PatternSyntaxHighlighter extends SyntaxHighlighter {
  /// Creates a highlighter that paints [rules] over the source.
  PatternSyntaxHighlighter({required List<SyntaxHighlightRule> rules, this.baseStyle})
    : rules = List<SyntaxHighlightRule>.unmodifiable(rules);

  /// The rules, in priority order.
  ///
  /// Where two rules match overlapping text, the earlier rule wins.
  final List<SyntaxHighlightRule> rules;

  /// The style every span inherits, and the style rule matches are merged over.
  ///
  /// Unmatched text is painted with this style alone. Defaults to null, which
  /// leaves the surrounding widget's style in charge.
  final TextStyle? baseStyle;

  @override
  TextSpan format(String source) {
    final List<_MatchCandidate> candidates = <_MatchCandidate>[];
    for (int ruleIndex = 0; ruleIndex < rules.length; ruleIndex++) {
      for (final Match match in rules[ruleIndex].pattern.allMatches(source)) {
        // A zero-length match would paint nothing and could make the sweep
        // below loop forever on the same offset.
        if (match.end > match.start) {
          candidates.add(_MatchCandidate(start: match.start, end: match.end, ruleIndex: ruleIndex));
        }
      }
    }
    // Claim in rule order so the documented "earlier rule wins" contract holds.
    // Candidates are gathered rule by rule, so a match overlapping text an
    // earlier rule already claimed is dropped whole.
    final List<_MatchCandidate> claimed = <_MatchCandidate>[];
    for (final _MatchCandidate candidate in candidates) {
      final bool overlaps = claimed.any(
        (_MatchCandidate c) => candidate.start < c.end && c.start < candidate.end,
      );
      if (!overlaps) {
        claimed.add(candidate);
      }
    }
    // Emission walks the source left to right; the claimed spans do not overlap.
    claimed.sort((_MatchCandidate a, _MatchCandidate b) => a.start.compareTo(b.start));

    final List<TextSpan> children = <TextSpan>[];
    int cursor = 0;
    for (final _MatchCandidate candidate in claimed) {
      if (candidate.start < cursor) {
        continue;
      }
      if (candidate.start > cursor) {
        children.add(TextSpan(text: source.substring(cursor, candidate.start)));
      }
      final TextStyle ruleStyle = rules[candidate.ruleIndex].style;
      children.add(
        TextSpan(
          text: source.substring(candidate.start, candidate.end),
          style: baseStyle == null ? ruleStyle : baseStyle!.merge(ruleStyle),
        ),
      );
      cursor = candidate.end;
    }
    if (cursor < source.length) {
      children.add(TextSpan(text: source.substring(cursor)));
    }

    return TextSpan(style: baseStyle, children: children);
  }
}

/// A match of one rule, before overlap resolution.
class _MatchCandidate {
  const _MatchCandidate({required this.start, required this.end, required this.ruleIndex});

  final int start;
  final int end;
  final int ruleIndex;
}
