This page explains how `zuraffa_markdown` lets you teach the parser **new syntax** rather than merely restyle existing syntax. The library itself ships no parser: it delegates parsing to the `markdown` package (`markdown: ^7.3.1`) and exposes exactly three constructor parameters that reach into that parser — `extensionSet`, `blockSyntaxes`, and `inlineSyntaxes` — plus the `builders` map that decides how the tags those syntaxes emit are turned into widgets. The scope here is the **parse-side extension surface**: composing extension sets, writing `InlineSyntax` and `BlockSyntax` subclasses, and satisfying the tag-name contract that binds a syntax to a builder. Builder API details belong to [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders).

Sources: [pubspec.yaml](pubspec.yaml#L18), [widget.dart](lib/src/widget.dart#L273-L282)

## The Three Extension Parameters and What They Actually Control

`MarkdownWidget` — the shared base of `Markdown` and `MarkdownBody` — declares `blockSyntaxes` (`List<md.BlockSyntax>?`), `inlineSyntaxes` (`List<md.InlineSyntax>?`), and `extensionSet` (`md.ExtensionSet?`) alongside `builders` (`Map<String, MarkdownElementBuilder>`, defaulting to an empty map). All three syntax parameters are nullable and all are forwarded verbatim by both concrete subclasses through `super.` parameters, so nothing about extension behavior differs between the scrolling and non-scrolling widgets. When `extensionSet` is omitted, the state layer substitutes `md.ExtensionSet.gitHubFlavored`, which is why GitHub-flavored tables, fenced code, autolinks, and strike-through work with no configuration at all.

Sources: [widget.dart](lib/src/widget.dart#L203-L226), [widget.dart](lib/src/widget.dart#L455-L478), [widget.dart](lib/src/widget.dart#L505-L530)

The parameters do not merge with each other; they are handed to a single `md.Document` constructor and the `markdown` package resolves precedence internally. The critical consequence is that **`extensionSet` is not additive** — passing `md.ExtensionSet.none` discards GitHub behavior entirely, and passing a custom set replaces the default rather than augmenting it. The document is also created with `encodeHtml: false`, so raw HTML in the source reaches the builder as parsed nodes instead of being escaped.

Sources: [widget.dart](lib/src/widget.dart#L369-L380)

| Parameter | Type | Default | Reaches | Primary use |
| --- | --- | --- | --- | --- |
| `extensionSet` | `md.ExtensionSet?` | `md.ExtensionSet.gitHubFlavored` | `md.Document.extensionSet` | Swap or compose the whole grammar (CommonMark, GFM, GitHub Web, custom) |
| `blockSyntaxes` | `List<md.BlockSyntax>?` | `null` | `md.Document.blockSyntaxes` | Add line-oriented constructs (callouts, custom fences, wiki blocks) |
| `inlineSyntaxes` | `List<md.InlineSyntax>?` | `null` | `md.Document.inlineSyntaxes` | Add span-level constructs (subscripts, wikilinks, emoji aliases) |
| `builders` | `Map<String, MarkdownElementBuilder>` | `{}` | `MarkdownBuilder.builders` | Render the tag a syntax emitted; keys are tag names |

Sources: [widget.dart](lib/src/widget.dart#L213-L221), [widget.dart](lib/src/widget.dart#L273-L304), [builder.dart](lib/src/builder.dart#L144-L148)

## Extension Data Flow: From Source String to Rendered Tag

Before tracing the hooks, the pipeline shape matters: syntaxes act **only during parsing**, builders act **only during traversal**, and the tag string is the sole contract between the two halves. A syntax that emits `md.Element.text('sub', …)` is inert unless a builder is registered under the key `'sub'`; conversely a builder registered under a tag no syntax produces is never invoked.

```mermaid
graph LR
    subgraph Parse["Parse phase (markdown package)"]
      DS["data: String"] --> DOC["md.Document"]
      ES["extensionSet"] --> DOC
      BS["blockSyntaxes"] --> DOC
      IS["inlineSyntaxes"] --> DOC
      DOC --> AST["List&lt;md.Node&gt; AST"]
    end
    subgraph Build["Build phase (MarkdownBuilder)"]
      AST --> VB["visitElementBefore"]
      AST --> VT["visitText"]
      AST --> VA["visitElementAfter"]
      BMAP["builders map"] --> VB
      BMAP --> VT
      BMAP --> VA
    end
    TAG["element.tag string"] -.->|"lookup key"| BMAP
```

Sources: [widget.dart](lib/src/widget.dart#L369-L406), [builder.dart](lib/src/builder.dart#L219-L231), [builder.dart](lib/src/builder.dart#L347-L349), [builder.dart](lib/src/builder.dart#L404-L411)

## Anatomy of an Inline Syntax

An `InlineSyntax` subclass supplies a `RegExp` pattern to `super` and overrides `onMatch(parser, match)`, whose contract is binary: return `true` after calling `parser.addNode(...)` to claim the match, or `false` to let other syntaxes try. The canonical minimal example is the subscript syntax used throughout the test suite and the example app, which matches `_` followed by digits and injects a `sub` element carrying the captured digits as text.

```dart
class SubscriptSyntax extends md.InlineSyntax {
  SubscriptSyntax() : super(_pattern);
  static const String _pattern = r'_([0-9]+)';

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element.text('sub', match[1]!));
    return true;
  }
}
```

Two idioms in the codebase are worth internalizing. First, attributes ride on the element rather than in the text: the wikilink syntax builds `md.Element('wikilink', [md.Element.text('span', link)])` and sets `attributes['href']` to the underscored link, and the color syntax stores a `color` attribute read back later by the builder. Second, when a custom node must be followed by sibling content, an explicit empty text node is appended — `parser.addNode(md.Text(''))` — to keep the inline stream well-formed for the builder's span assembly.

Sources: [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L203-L213), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L231-L245), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L292-L306), [example/lib/demos/subscript_syntax_demo.dart](example/lib/demos/subscript_syntax_demo.dart#L149-L159)

## Anatomy of a Block Syntax

A `BlockSyntax` subclass is line-oriented and therefore has a different contract: `pattern` (a `RegExp`), an optional `canParse(parser)` gate, and `parse(parser)` which must consume lines via `parser.advance()` and return a `md.Node` (or `null` to decline). The single-line note callout is the simplest form — it reads `parser.current`, advances once, and returns an element whose only child is a text node sliced from the line content. The paired-tag block is the more instructive form: `canParse` inspects the current line for an opening marker, and `parse` loops on `parser.current.content` and `parser.isDone` until it sees the closing marker, accumulating raw lines into a `StringBuffer` and stashing the result in `element.attributes['content']` on an element created with `md.Element.empty('custom')`.

Sources: [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L362-L372), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L396-L424)

| Aspect | `md.InlineSyntax` | `md.BlockSyntax` |
| --- | --- | --- |
| Matching unit | Substring within a line, via `RegExp` | Whole line(s), via `pattern` / `canParse` |
| Callback | `onMatch(parser, match)` → `bool` | `parse(parser)` → `md.Node?` |
| Advance mechanism | Implicit; `parser.addNode` | Explicit `parser.advance()`; `parser.isDone` |
| Emitted node | Usually `md.Element.text(tag, …)` | `md.Element(tag, children)` or `md.Element.empty(tag)` |
| Builder hook that fires | Inline branch of `visitElementAfter` | Block branch, plus `visitText` for children |
| Reference impls | `SubscriptSyntax`, `WikilinkSyntax`, `ContainerSyntax` | `NoteSyntax`, `CustomTagBlockSyntax` |

Sources: [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L203-L266), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L347-L372)

## Block versus Inline: The `isBlockElement()` Switch

Whether a custom tag is laid out as a block or inline is decided by the **builder**, not the syntax. During `build`, the builder iterates the `builders` map and appends every key whose `isBlockElement()` returns `true` into the module-level `_kBlockTags` list, so classification via `_isBlockTag` succeeds for the rest of the pass. Both `visitElementBefore` and `visitElementAfter` compute `isBlock` as `_isBlockTag(tag) || (builders.containsKey(tag) && builders[tag]!.isBlockElement())`, which means a custom block tag gets its own `_BlockElement` frame, is separated from siblings by `styleSheet.blockSpacing`, and has its children collected into a `Column` before the builder's widget replaces it. A custom tag without `isBlockElement() == true` is treated as inline: its children are merged into the surrounding `Wrap`, and a returned widget is spliced into the parent's inline span list.

Sources: [builder.dart](lib/src/builder.dart#L13-L36), [builder.dart](lib/src/builder.dart#L198-L202), [builder.dart](lib/src/builder.dart#L233-L235), [builder.dart](lib/src/builder.dart#L386-L411), [builder.dart](lib/src/builder.dart#L731-L738)

Two structural caveats follow from this design. Because `_kBlockTags` is a library-level mutable list that is **appended to but never cleared**, registering a block builder in one widget permanently promotes that tag to block status for every later parse in the same isolate. And because classification is per-tag, a syntax/builder pair must agree: `NoteBuilder` and `CustomTagBlockBuilder` both return `true` from `isBlockElement()`, which is precisely what makes `[!NOTE] …` and `{{custom}} … {{/custom}}` render as blocks in the tests.

Sources: [builder.dart](lib/src/builder.dart#L13-L32), [builder.dart](lib/src/builder.dart#L198-L202), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L347-L360), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L374-L377)

## Extension Set Recipes

Because `extensionSet` replaces rather than augments, the library's own examples compose sets explicitly. The three recurring recipes are: **isolation** (`md.ExtensionSet.none` plus only your syntaxes, the pattern used by every case in the custom syntax test suite), **augmentation** (reuse `gitHubFlavored.blockSyntaxes` and prepend your inline syntax to `gitHubFlavored.inlineSyntaxes` so your syntax wins ties), and **subclassing** an existing syntax to intercept matches and fall through to `super.onMatch` otherwise.

```dart
// Augment GFM with inline emoji tags (README recipe)
Markdown(
  data: 'Insert emoji :smiley: here',
  extensionSet: md.ExtensionSet(
    md.ExtensionSet.gitHubFlavored.blockSyntaxes,
    <md.InlineSyntax>[md.EmojiSyntax(), ...md.ExtensionSet.gitHubFlavored.inlineSyntaxes],
  ),
);

// Extend an existing syntax instead of replacing it
class ExtendedEmojiSyntax extends md.EmojiSyntax {
  static const Map<String, String> alternateTags = <String, String>{'thumbsup': '👍', 'thumbsdown': '👎'};
  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final String? emoji = alternateTags[match[1]!];
    if (emoji != null) { parser.addNode(md.Text(emoji)); return true; }
    return super.onMatch(parser, match);
  }
}
```

The example app wraps the four package-provided sets in a `MarkdownExtensionSet` enum with a `value` getter, which is the cleanest way to drive a runtime switch — the basic demo binds that enum to a dropdown and rebuilds with `extensionSet: _extensionSet.value`.

Sources: [example/lib/readme_excerpts.dart](example/lib/readme_excerpts.dart#L40-L55), [example/lib/demos/extended_emoji_demo.dart](example/lib/demos/extended_emoji_demo.dart#L104-L116), [example/lib/shared/markdown_extensions.dart](example/lib/shared/markdown_extensions.dart#L10-L38), [example/lib/demos/basic_markdown_demo.dart](example/lib/demos/basic_markdown_demo.dart#L74-L106)

| Recipe | Code shape | When to use |
| --- | --- | --- |
| Isolation | `extensionSet: md.ExtensionSet.none` + `blockSyntaxes` / `inlineSyntaxes` | You want only your grammar; tests use this for determinism |
| Augmentation | `md.ExtensionSet(gfm.blockSyntaxes, [MySyntax(), ...gfm.inlineSyntaxes])` | Keep GFM and add a construct; prepend to win precedence |
| Subclass interception | `extends md.EmojiSyntax` overriding `onMatch`, `super.onMatch` fallback | Modify a few matches of an existing syntax |
| Set swap | `md.ExtensionSet.commonMark` / `.gitHubWeb` | Target a different Markdown dialect wholesale |

Sources: [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L17-L27), [example/lib/demos/extended_emoji_demo.dart](example/lib/demos/extended_emoji_demo.dart#L87-L92), [example/lib/shared/markdown_extensions.dart](example/lib/shared/markdown_extensions.dart#L26-L37)

## Styling Custom Tags

A custom tag has **no entry** in the default style map, which is populated with exactly the standard tags (`a`, `p`, `li`, `code`, `pre`, `h1`–`h6`, `em`, `strong`, `del`, `blockquote`, `img`, `table`, `th`, `tr`, `td`). The builder passes `styleSheet.styles[tag]` as `preferredStyle` and the enclosing inline style as `parentStyle`, so both arrive as `null` for a novel tag unless you inject one. Since `MarkdownStyleSheet.styles` exposes the underlying mutable map, `styleSheet.styles['sub'] = TextStyle(...)` is the supported way to give a custom tag a style, and the builder implementations that care about inherited typography — such as `InlineTextColorElementBuilder`, which reads `parentStyle` to preserve the header's font size while overriding color — depend on that value being present.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L85-L106), [style_sheet.dart](lib/src/style_sheet.dart#L824-L826), [builder.dart](lib/src/builder.dart#L404-L410), [builder.dart](lib/src/builder.dart#L495-L501), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L308-L329)

## The Builder Side of the Contract

A syntax is only half of an extension; the render half is a `MarkdownElementBuilder` subclass, whose lifecycle hooks are `visitElementBefore(element)`, `visitText(text, preferredStyle)`, `visitElementAfterWithContext(context, element, preferredStyle, parentStyle)`, and `isBlockElement()`. `visitElementAfterWithContext` is the current entry point and **defaults to delegating to `visitElementAfter`**, which is `@Deprecated` — new code should override the context-aware variant, as `CustomTagBlockBuilder` and `InlineTextColorElementBuilder` do, while older demos still override the deprecated method. Returning `null` from any hook means "keep the default rendering"; returning a widget means "this widget represents the entire element".

Sources: [widget.dart](lib/src/widget.dart#L89-L136), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L374-L394), [example/lib/demos/subscript_syntax_demo.dart](example/lib/demos/subscript_syntax_demo.dart#L133-L147)

Inline replacement has one non-obvious semantic: when an inline builder returns a widget, the builder **clears all accumulated inline children** before inserting it, rather than replacing only the first child. This behavior was fixed for issue #132, where link text split by an unpaired `_` or `*` delimiter produced multiple text nodes and the trailing node leaked through to render twice. Block-level text interception is separate: `visitText` consults `builders[_blocks.last.tag!]` first, which is how `NoteBuilder` wraps each raw text line in a `ColoredBox` without ever implementing `visitElementAfter`.

Sources: [builder.dart](lib/src/builder.dart#L495-L510), [builder.dart](lib/src/builder.dart#L347-L349), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L170-L200)

Inline widgets that must participate in text layout should be wrapped in a `WidgetSpan` inside `Text.rich`; `_mergeInlineChildren` recognizes such widgets as non-text, keeps them unmixed with adjacent `TextSpan`s, and the tests assert both the `WidgetSpan` presence and its `PlaceholderAlignment.middle` alignment.

Sources: [builder.dart](lib/src/builder.dart#L816-L859), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L268-L287), [test/inline_widget_test.dart](test/inline_widget_test.dart#L17-L45)

## Interaction Sequence for a Custom Inline Tag

```mermaid
sequenceDiagram
    participant U as App code
    participant W as MarkdownWidget
    participant P as md.Document
    participant S as InlineSyntax
    participant B as MarkdownBuilder
    participant E as MarkdownElementBuilder
    U->>W: Markdown(inlineSyntaxes: [SubscriptSyntax()], builders: {'sub': …})
    W->>P: md.Document(extensionSet, blockSyntaxes, inlineSyntaxes)
    P->>S: onMatch(parser, match) for "_2"
    S->>P: addNode(Element.text('sub', '2'))
    P-->>B: AST node with tag 'sub'
    B->>E: visitElementBefore(element)
    B->>E: visitText(text, preferredStyle)
    B->>E: visitElementAfterWithContext(ctx, element, preferred, parent)
    E-->>B: Widget (or null)
    B-->>W: List of child widgets
```

Sources: [widget.dart](lib/src/widget.dart#L369-L406), [builder.dart](lib/src/builder.dart#L219-L231), [builder.dart](lib/src/builder.dart#L382-L411)

## Behavioral Limits and Troubleshooting

Extensions are parsed once per `data` or `styleSheet` change: `didUpdateWidget` compares only `widget.data` and `widget.styleSheet`, so mutating `extensionSet`, `inlineSyntaxes`, `blockSyntaxes`, or `builders` on an existing widget does **not** trigger a reparse. To switch dialects at runtime, change `data`, or force a rebuild with a distinct widget key. Beyond that, three limits are documented in the source itself: the inline color syntax is explicitly incomplete and will not handle nested emphasis inside a colored span; `TaskListSyntax` is deprecated in favor of native checkbox support; and vertical alignment of custom text spans is not controllable, which is why the subscript builder substitutes Unicode subscript glyphs instead of a baseline shift.

Sources: [widget.dart](lib/src/widget.dart#L355-L361), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L289-L291), [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L218-L228), [widget.dart](lib/src/widget.dart#L583-L603)

| Symptom | Root cause | Fix |
| --- | --- | --- |
| Custom tag renders as plain text | No builder registered for the emitted tag, or key typo | Register `builders: {'sub': SubscriptBuilder()}` with the exact tag string |
| GFM tables/code broke after adding a syntax | `extensionSet` replaced the default set | Compose: reuse `gitHubFlavored.blockSyntaxes` / `inlineSyntaxes` |
| Custom block renders inline | Builder missing `isBlockElement() => true` | Override `isBlockElement()`; note the tag is then globally promoted |
| New syntax ignored after hot-state change | `didUpdateWidget` watches only `data` / `styleSheet` | Change `data` or use a new widget key |
| Duplicate trailing text (issue #132) | Inline builder replaced only `children[0]` | Already fixed; children are cleared — keep the builder returning the full widget |
| Custom tag unstyled / wrong size | No `styles[tag]` entry, `preferredStyle` null | Inject `styleSheet.styles['tag']`, or derive from `parentStyle` |

Sources: [widget.dart](lib/src/widget.dart#L293-L304), [builder.dart](lib/src/builder.dart#L198-L202), [builder.dart](lib/src/builder.dart#L495-L510), [style_sheet.dart](lib/src/style_sheet.dart#L824-L826)

## Verifying an Extension

The executable specification for this surface is `test/custom_syntax_test.dart`, which exercises each pairing under `md.ExtensionSet.none` and asserts the resulting widget shape: subscript glyph substitution, a `ColoredBox` block from `NoteSyntax`, a paired-tag block, a `wikilink` span carrying a `TapGestureRecognizer`, `WidgetSpan` embedding, `parentStyle` inheritance for inline color, and the two issue-#132 regressions. Runnable counterparts live in the example app as the subscript and extended-emoji demos, so a new syntax can be validated in the same two places the maintainers use.

Sources: [test/custom_syntax_test.dart](test/custom_syntax_test.dart#L15-L201), [example/lib/demos/subscript_syntax_demo.dart](example/lib/demos/subscript_syntax_demo.dart#L114-L131), [example/lib/demos/extended_emoji_demo.dart](example/lib/demos/extended_emoji_demo.dart#L75-L102)

## Where to Go Next

With the parse-side surface in hand, the natural continuation is the render-side catalog of hooks in [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders), which covers `paddingBuilders`, `imageBuilder`, `checkboxBuilder`, and `bulletBuilder` in depth. For the traversal mechanics that make the block/inline distinction consequential, read [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction); for why a syntax change may not repaint, see [Widget Layer and State Lifecycle Management](6-widget-layer-and-state-lifecycle-management). Styling custom tags connects to [MarkdownStyleSheet Construction, Copying, and Merging](10-markdownstylesheet-construction-copying-and-merging), the demos are catalogued in [Exploring the Example Application and Demos](4-exploring-the-example-application-and-demos), and the test harness that guards these behaviors is described in [Unit, Golden, and On-Device Integration Test Suites](13-unit-golden-and-on-device-integration-test-suites).