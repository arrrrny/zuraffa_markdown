part of '../widget.dart';

/// Recognises the inline HTML line-break tags `<br>`, `<br/>` and `<br />` and
/// emits a `br` element, which the builder renders as a newline.
///
/// The Markdown parser treats inline HTML as literal text, so without this the
/// tag is displayed verbatim. Inline syntaxes are never evaluated inside code
/// spans or code blocks, so `<br>` there stays literal.
class _BrSyntax extends md.InlineSyntax {
  _BrSyntax() : super(r'<br\s*/?>', startCharacter: 0x3C, caseSensitive: false);

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element('br', <md.Node>[]));
    return true;
  }
}

/// Recognises a strong emphasis run closed and immediately reopened by four
/// asterisks, where the reopened run ends in punctuation: `**word****:**`.
///
/// The Markdown parser treats the `****` as a closing run only, so it closes
/// the emphasis and leaves the remaining `**` as literal text
/// (`<strong>word</strong>**:**`). Splitting the run into a close and an open
/// keeps the punctuation bold instead: `<strong>word:</strong>`.
/// Inline syntaxes are never evaluated inside code spans or code blocks, so
/// asterisks there stay literal.
class _AsteriskRunSyntax extends md.InlineSyntax {
  // The content must end in a non-space so the `****` run closes the emphasis
  // (a left-flanking run opens instead), and the trailing `**` must not open a
  // later strong run (`(?!\w)`) or it would strand that run's closer.
  _AsteriskRunSyntax() : super(r'\*\*([^*\n]*?[^\s*])\*\*\*\*([^\w\s*]+)\*\*(?!\w)', startCharacter: 0x2A);

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    // Parse the merged content so any inline markup inside it still renders.
    final List<md.Node> children = parser.document.parseInline('${match[1]}${match[2]}');
    parser.addNode(md.Element('strong', children));
    return true;
  }
}

/// Recognises a strong emphasis run whose closing delimiter CommonMark
/// rejects only because an attached suffix follows it: `**"text"**처럼`.
///
/// The closing run is preceded by punctuation (the quote) and followed by a
/// non-whitespace, non-punctuation character (the particle), so it is not
/// right-flanking and the standard parser leaves both markers literal. This
/// syntax closes the run anyway, keeping the suffix as normal text, and only
/// for that exact shape: an opener the flanking rules accept, content ending
/// in punctuation, an attached suffix, and neither delimiter
/// backslash-escaped. Inline syntaxes are never evaluated inside code spans
/// or code blocks, so asterisks there stay literal.
///
/// Opt-in through [MarkdownWidget.relaxedEmphasis].
class _RelaxedStrongEmphasisSyntax extends md.InlineSyntax {
  _RelaxedStrongEmphasisSyntax() : super(r'\*\*([^*\n]+?)\*\*', startCharacter: 0x2A);

  @override
  bool tryMatch(md.InlineParser parser, [int? startMatchPos]) {
    startMatchPos ??= parser.pos;
    final Match? match = pattern.matchAsPrefix(parser.source, startMatchPos);
    if (match == null || !_relaxes(parser.source, startMatchPos, match)) {
      return false;
    }
    parser.writeText();
    onMatch(parser, match);
    parser.consume(match[0]!.length);
    return true;
  }

  /// Whether [match] is the suffix-attached shape the flanking rules reject.
  bool _relaxes(String source, int start, Match match) {
    // A backslash-escaped delimiter is literal text, never emphasis. Only an
    // ODD run of consecutive backslashes escapes the opener: an escaped
    // backslash (`\\`) leaves the following opener unescaped.
    int backslashes = 0;
    while (start - 1 - backslashes >= 0 && source[start - 1 - backslashes] == '\\') {
      backslashes++;
    }
    if (backslashes.isOdd) {
      return false;
    }
    final String content = match[1]!;
    final String first = _charAt(content, 0);
    final String last = _charBefore(content, content.length);
    // The opener must be able to open emphasis under the flanking rules.
    if (!_canOpen(source, start, first)) {
      return false;
    }
    // Only a punctuation-preceded closer is blocked by the flanking rules.
    if (!md.DelimiterRun.unicodePunctuationPattern.hasMatch(last) || last == '\\') {
      return false;
    }
    // [Match.end] is already an absolute index into [source].
    final int after = match.end;
    if (after >= source.length) {
      return false;
    }
    final String next = _charAt(source, after);
    // Whitespace or punctuation after the run already makes it right-flanking.
    return !md.DelimiterRun.unicodeWhitespace.contains(next) &&
        !md.DelimiterRun.unicodePunctuationPattern.hasMatch(next);
  }

  /// Whether the `**` opener at [start] can open a strong run under
  /// CommonMark's flanking rules (strong emphasis never allows intraword
  /// delimiters).
  static bool _canOpen(String source, int start, String first) {
    final String? before = start == 0 ? null : _charBefore(source, start);
    final bool precededByWhitespace = before == null || md.DelimiterRun.unicodeWhitespace.contains(before);
    final bool precededByPunctuation =
        before != null && !precededByWhitespace && md.DelimiterRun.unicodePunctuationPattern.hasMatch(before);
    final bool followedByWhitespace = md.DelimiterRun.unicodeWhitespace.contains(first);
    final bool followedByPunctuation =
        !followedByWhitespace && md.DelimiterRun.unicodePunctuationPattern.hasMatch(first);
    final bool isLeftFlanking =
        !followedByWhitespace && (!followedByPunctuation || precededByWhitespace || precededByPunctuation);
    final bool isRightFlanking =
        !precededByWhitespace && (!precededByPunctuation || followedByWhitespace || followedByPunctuation);
    return isLeftFlanking && (!isRightFlanking || precededByPunctuation);
  }

  /// The full code point at [index] of [s], returning the whole surrogate
  /// pair when [index] holds the high surrogate of a non-BMP character instead
  /// of a lone UTF-16 half.
  static String _charAt(String s, int index) {
    final int unit = s.codeUnitAt(index);
    if (unit >= 0xD800 && unit <= 0xDBFF && index + 1 < s.length) {
      final int next = s.codeUnitAt(index + 1);
      if (next >= 0xDC00 && next <= 0xDFFF) {
        return s.substring(index, index + 2);
      }
    }
    return s.substring(index, index + 1);
  }

  /// The full code point ending at [end] of [s], returning the whole surrogate
  /// pair when [end - 1] holds the low surrogate of a non-BMP character
  /// instead of a lone UTF-16 half.
  static String _charBefore(String s, int end) {
    final int unit = s.codeUnitAt(end - 1);
    if (unit >= 0xDC00 && unit <= 0xDFFF && end - 2 >= 0) {
      final int prev = s.codeUnitAt(end - 2);
      if (prev >= 0xD800 && prev <= 0xDBFF) {
        return s.substring(end - 2, end);
      }
    }
    return s.substring(end - 1, end);
  }

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    // Parse the content so any inline markup inside it still renders.
    final List<md.Node> children = parser.document.parseInline(match[1]!);
    parser.addNode(md.Element('strong', children));
    return true;
  }
}

/// Parse [task list items](https://github.github.com/gfm/#task-list-items-extension-).
///
/// This class is no longer used as Markdown now supports checkbox syntax natively.
@Deprecated('Use [OrderedListWithCheckBoxSyntax] or [UnorderedListWithCheckBoxSyntax]')
class TaskListSyntax extends md.InlineSyntax {
  /// Creates a new instance.
  @Deprecated('Use [OrderedListWithCheckBoxSyntax] or [UnorderedListWithCheckBoxSyntax]')
  TaskListSyntax() : super(_pattern);

  static const String _pattern = r'^ *\[([ xX])\] +';

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final md.Element el = md.Element.withTag('input');
    el.attributes['type'] = 'checkbox';
    el.attributes['disabled'] = 'true';
    el.attributes['checked'] = '${match[1]!.trim().isNotEmpty}';
    parser.addNode(el);
    return true;
  }
}

/// An interface for an padding builder for element.
abstract class MarkdownPaddingBuilder {
  /// Called when an Element has been reached, before its children have been
  /// visited.
  void visitElementBefore(md.Element element) {}

  /// Called when a widget node has been rendering and need tag padding.
  EdgeInsets getPadding() => EdgeInsets.zero;
}

/// Parses a thematic break (`---`, `***`, `___` and spaced variants) as a
/// horizontal rule even when the preceding line is paragraph text.
///
/// CommonMark hands a `---` line that follows a paragraph to
/// [md.SetextHeaderSyntax], which turns the paragraph into an `<h2>`. Users
/// read that line as a rule (issue #75), so this syntax is registered ahead of
/// the standard ones and interrupts the paragraph as a rule instead. `===`
/// setext headings are unaffected because `=` is not a thematic break.
class _ThematicBreakSyntax extends md.BlockSyntax {
  const _ThematicBreakSyntax();

  static const md.HorizontalRuleSyntax _rule = md.HorizontalRuleSyntax();

  @override
  RegExp get pattern => _rule.pattern;

  @override
  md.Node parse(md.BlockParser parser) => _rule.parse(parser);
}

/// Parses a [_blankLineMarker] line as a `blankline` element.
///
/// [_withPreservedBlankLines] injects the sentinel for every extra blank line
/// the block parser would collapse. Turning it into an element here keeps the
/// sentinel out of the text the builder renders: the builder draws the element
/// as exactly one line of empty space instead of a paragraph.
class _BlankLineSyntax extends md.BlockSyntax {
  const _BlankLineSyntax();

  @override
  RegExp get pattern => RegExp('^$_blankLineMarker[ \t]*\$');

  @override
  md.Node parse(md.BlockParser parser) {
    parser.advance();
    return md.Element('blankline', <md.Node>[]);
  }
}

/// Zero-width space sentinel for a preserved blank line.
///
/// [_BlankLineSyntax] turns a line holding only this character into a
/// `blankline` element, which the builder renders as pure vertical space: the
/// sentinel never reaches the widget tree, so it is not rendered, copied or
/// reported to a selection callback.
const String _blankLineMarker = '\u200B';

final RegExp _fencePattern = RegExp(r'^ {0,3}(`{3,}|~{3,})(.*)$');
final RegExp _containerLinePattern = RegExp(r'^(\t| {0,3}([-*+]|\d{1,9}[.)])(\s|$)| {0,3}>| {0,3}\|| )');

/// Re-inserts blank lines the Markdown block parser would collapse.
///
/// The parser treats any run of blank lines as one block separator, so three
/// or four newlines render exactly like two. For each run of two or more blank
/// lines between two top-level blocks, this keeps the first as the normal
/// separator and turns every extra one into a [_blankLineMarker] line, which
/// [_BlankLineSyntax] parses as a `blankline` element. Fenced code blocks are
/// left byte-for-byte untouched, and runs that touch a list, blockquote, table
/// or indented continuation are skipped so the inserted line cannot break a
/// container block apart.
List<String> _withPreservedBlankLines(List<String> lines) {
  final List<String> result = <String>[];
  String? fence;
  int index = 0;
  while (index < lines.length) {
    final String line = lines[index];
    final RegExpMatch? fenceMatch = _fencePattern.firstMatch(line);
    if (fenceMatch != null) {
      final String marker = fenceMatch.group(1)!;
      final String info = fenceMatch.group(2) ?? '';
      if (fence == null) {
        // CommonMark: a backtick fence's info string must not contain a
        // backtick, otherwise the line is ordinary text.
        if (marker[0] != '`' || !info.contains('`')) {
          fence = marker;
        }
      } else if (marker[0] == fence[0] && marker.length >= fence.length && info.trim().isEmpty) {
        // Only a closing fence ends the block: same character, at least as
        // many markers as the opener, and no info string.
        fence = null;
      }
      result.add(line);
      index++;
      continue;
    }
    if (fence != null || line.trim().isNotEmpty) {
      result.add(line);
      index++;
      continue;
    }
    int end = index;
    while (end < lines.length && lines[end].trim().isEmpty) {
      end++;
    }
    final int run = end - index;
    final String? previous = result.isEmpty ? null : result.last;
    final String? next = end < lines.length ? lines[end] : null;
    final bool preserve =
        run >= 2 &&
        previous != null &&
        next != null &&
        !_containerLinePattern.hasMatch(previous) &&
        !_containerLinePattern.hasMatch(next);
    if (preserve) {
      result.add('');
      for (int extra = 1; extra < run; extra++) {
        result.add(_blankLineMarker);
        result.add('');
      }
    } else {
      result.addAll(lines.sublist(index, end));
    }
    index = end;
  }
  return result;
}
