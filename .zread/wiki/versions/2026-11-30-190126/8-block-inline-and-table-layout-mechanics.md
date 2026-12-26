The layout subsystem of `zuraffa_markdown` is a **three-lane streaming assembler**: a single `md.NodeVisitor` (`MarkdownBuilder`) walks the markdown AST once and routes every node into one of three parallel stacks — `_blocks`, `_inlines`, and `_tables` — each of which accumulates widgets until the matching close tag fires, at which point the assembled subtree is flushed into its parent lane. This page dissects those three lanes, the merge passes that coalesce adjacent text spans, and the table-specific pipeline that converts GFM pipe syntax into Flutter `Table` widgets with configurable column-width and scroll behavior.

Sources: [builder.dart](lib/src/builder.dart#L13-L74), [widget.dart](lib/src/widget.dart#L369-L407)

## The Three-Lane Stack Architecture

Before examining the mechanics, the core mental model: the builder never constructs a widget tree top-down. Instead it maintains three independent stacks that mirror the nesting depth of the markdown source, and the `visitElementBefore` / `visitElementAfter` pair pushes and pops those stacks. A block tag (`p`, `h1`–`h6`, `li`, `blockquote`, `pre`, `ol`, `ul`, `hr`, `table`, `thead`, `tbody`, `tr`, `section`) is classified by the module-level `_kBlockTags` registry; everything else is treated as inline.

```mermaid
flowchart LR
    AST[md.Node AST] --> V{MarkdownBuilder<br/>NodeVisitor}
    V -->|isBlockTag| B[("_blocks<br/>List&lt;_BlockElement&gt;")]
    V -->|inline tag| I[("_inlines<br/>List&lt;_InlineElement&gt;")]
    V -->|table/tr/td| T[("_tables<br/>List&lt;_TableElement&gt;")]
    B -->|visitElementAfter| C["Column / Row /<br/>DecoratedBox / Container"]
    I -->|flush| W["Wrap +<br/>optional Padding"]
    T -->|table close| TB["Table +<br/>optional Scrollbar"]
    C --> ROOT["root _blocks.single.children<br/>→ MarkdownBody / Markdown"]
    W --> ROOT
    TB --> ROOT
```

The classification predicate is deliberately extensible: at the top of `build()`, any registered custom `MarkdownElementBuilder` whose `isBlockElement()` returns true is appended to `_kBlockTags`, so third-party block syntaxes participate in the same routing without forking the visitor. The three stacks are cleared at the start of every `build()` call, and three `assert` statements at the end enforce that `_tables`, `_inlines`, and `_isInBlockquote` have all been fully drained — a structural invariant that catches unbalanced markdown before it reaches the widget tree.

Sources: [builder.dart](lib/src/builder.dart#L13-L38), [builder.dart](lib/src/builder.dart#L178-L217)

## Block Lane: Vertical Stacking with Spacer Injection

Each `_BlockElement` is a lightweight container holding a `tag` and a `List<Widget> children`. When `visitElementAfter` fires for a block tag, the element is popped and a `defaultChild()` closure wraps its accumulated children in a `Column` whose `mainAxisSize` is always `min` and whose `crossAxisAlignment` is `stretch` unless `fitContent` is true (in which case `start`). If the block has no children, a `SizedBox` is emitted as a zero-height placeholder.

The critical spacing mechanic lives in `_addBlockChild`: **before** appending any child to a non-empty parent, it inserts a `SizedBox(height: styleSheet.blockSpacing)` as a separator. This means block spacing is applied uniformly between siblings at every nesting level — top-level paragraphs, list items, and nested blockquote content all receive identical inter-block rhythm without any margin-collapsing logic.

| Block tag | Post-processing wrapper applied in `visitElementAfter` |
|---|---|
| `ul` / `ol` | (none — container only; `li` children are wrapped individually) |
| `li` | `Row` with fixed-width bullet `SizedBox` + `Flexible` content |
| `blockquote` | `DecoratedBox(blockquoteDecoration)` + `Padding(blockquotePadding)` |
| `pre` | `Container(codeblockDecoration)` + horizontal `SingleChildScrollView` + `Scrollbar` |
| `hr` | `Container(horizontalRuleDecoration)` |
| `table` | `Table` (+ optional horizontal scroll + `ClipRRect`) |
| `p`, `h1`–`h6` | (none — children flushed as a `Wrap` by `_addAnonymousBlockIfNeeded`) |

The `Column` produced by `defaultChild()` is frequently short-circuited: a custom builder's `visitElementAfterWithContext` result takes precedence via the `??` operator, so an extension can replace the entire default layout for its tag.

Sources: [builder.dart](lib/src/builder.dart#L383-L485), [builder.dart](lib/src/builder.dart#L731-L738)

## Inline Lane: Nested Span Stacking and Style Inheritance

The inline lane handles everything that is not a block tag — `a`, `em`, `strong`, `del`, `code`, `img`, `br`, `sup`, `th`, `td`. `_addParentInlineIfNeeded` lazily seeds the stack with a synthetic root `_InlineElement` whose style is `styleSheet.blockquote` when inside a blockquote, otherwise the style for the enclosing block tag. Each nested inline tag then pushes a new `_InlineElement` whose style is computed as `parentStyle.merge(tagStyle)` — this is the mechanism by which `<strong><em>text</em></strong>` accumulates bold+italic without any explicit style resolution pass.

Text nodes arrive via `visitText`, which applies GFM soft-line-break normalization (collapsing ` ?\n *` to a single space unless `softLineBreak` is enabled) and strips leading spaces when the last visited tag is one of `ul`, `ol`, `li`, `p`, `br`. The text becomes a `TextSpan` (carrying the current inline style and the most recent link `GestureRecognizer` if any) wrapped by `_buildRichText`, and is appended to the current inline's children.

When an inline close tag fires, `current.children` are spliced into `parent.children` — the inline element itself never becomes a widget; only its accumulated children propagate upward. Three special cases intercept this flow: `img` appends an image widget (optionally wrapped in a `GestureDetector` if inside a link); `br` appends a newline `TextSpan`; `sup` rewrites the last child's `TextSpan` with the `sups` font feature enabled.

Sources: [builder.dart](lib/src/builder.dart#L64-L74), [builder.dart](lib/src/builder.dart#L286-L297), [builder.dart](lib/src/builder.dart#L311-L380), [builder.dart](lib/src/builder.dart#L486-L577)

## Inline Flushing: `_addAnonymousBlockIfNeeded` and the Wrap

The inline lane cannot flush itself directly into the block lane — it must first be converted into a single widget. `_addAnonymousBlockIfNeeded` is called at every block boundary (block open, block close, and end of `build()`). It takes the single remaining `_InlineElement`, runs `_mergeInlineChildren` over its children, wraps the result in a `Wrap` with `crossAxisAlignment: WrapCrossAlignment.center` and an `alignment` derived from the enclosing block tag via `_wrapAlignmentForBlockTag`, applies optional per-tag `Padding` from `_textPaddingForBlockTag` (or a registered `MarkdownPaddingBuilder`), and hands the result to `_addBlockChild`.

```mermaid
flowchart TD
    A["visitText / inline close"] --> B["_inlines.last.children"]
    B --> C{"block boundary?"}
    C -->|_addAnonymousBlockIfNeeded| D["_mergeInlineChildren"]
    D --> E["Wrap(center, alignment)"]
    E --> F{"textPadding == 0?"}
    F -->|yes| G["_addBlockChild(wrap)"]
    F -->|no| H["Padding > Wrap"]
    H --> G
    G --> I["SizedBox(blockSpacing) if parent non-empty"]
    I --> J["parent.children.add(child)"]
```

The alignment mapping is total: `_wrapAlignmentForBlockTag` switches on the block tag to return `styleSheet.textAlign`, `h1Align`…`h6Align`, `unorderedListAlign`, `orderedListAlign`, `blockquoteAlign`, or `codeblockAlign`, defaulting to `WrapAlignment.start`. `_textAlignForBlockTag` then derives the `TextAlign` from that `WrapAlignment` (with `spaceAround`/`spaceBetween`/`spaceEvenly` all mapping to `TextAlign.justify`), and this `TextAlign` is threaded into `_mergeInlineChildren` so that merged text widgets carry the correct alignment.

Sources: [builder.dart](lib/src/builder.dart#L740-L776), [builder.dart](lib/src/builder.dart#L861-L929)

## Span Merging: Coalescing Adjacent Text Widgets

`_mergeInlineChildren` is the most algorithmically dense routine in the layout pipeline. It exists because inline children arrive as a flat list of `Text`/`SelectableText`/`RichText` widgets (text) and arbitrary widgets (images, custom builders), and adjacent text widgets must be coalesced into one so that (a) table cell alignment — which is only discovered after text creation — can be enforced, and (b) the widget tree stays compact.

The algorithm iterates children, tracking `lastIsText`. When two text widgets are adjacent, it extracts their `InlineSpan`s via `_getInlineSpanFromSpan` (which flattens one level of `TextSpan.children`, merging each child's style with the parent span's style), concatenates the span lists, runs `_mergeSimilarTextSpans` to fuse consecutive spans with identical `recognizer`, `semanticsLabel`, and `style`, and rebuilds a single `_buildRichText` widget with the forced `textAlign`. Non-text widgets break the chain and are passed through untouched.

`_mergeSimilarTextSpans` is a single-pass fold: it compares each span against the last accumulated span and, on a style match, replaces the pair with a new `TextSpan` whose `text` is the concatenation of both `toPlainText()` values. The comment at the call site notes this is "the last chance to enforce the desired column alignment" — a direct reference to the table pipeline's need to defer alignment until `th`/`td` close.

Sources: [builder.dart](lib/src/builder.dart#L778-L859), [builder.dart](lib/src/builder.dart#L931-L972)

## RichText Construction and Strut Normalization

`_buildRichText` is the single chokepoint through which every text widget in the document passes. It computes a `StrutStyle` from the span's own base style (falling back to `styleSheet.p`) with `forceStrutHeight: true` and `leading: 0`. The documented intent is to **force a consistent line height within each text block** so that mixed font weights (e.g. bold spans inside a normal paragraph) no longer shift the baseline — while headers and blockquotes keep their own correct height because the base style is span-derived, not paragraph-derived. In selectable mode it emits `SelectableText.rich` (wiring `onSelectionChanged`, `onTap`, `contextMenuBuilder`); otherwise `Text.rich`. A `UniqueKey` is attached by default to prevent the same link handler being reused across spans with identical text.

Sources: [builder.dart](lib/src/builder.dart#L974-L1013), [test/text_test.dart](test/text_test.dart#L258-L300)

## Table Lane: Row Accumulation and Cell Wrapping

The table lane is the only lane with its own dedicated stack (`_tables`). The lifecycle is strictly nested: `table` open pushes a `_TableElement`; each `tr` open appends a `TableRow` to `_tables.single.rows` with a decoration chosen by row index parity — row 0 gets `tableHeadCellsDecoration ?? tableCellsDecoration`, even rows get `tableCellsDecoration`, odd rows get `null`; `th`/`td` close calls `_buildTableCell` and appends the result to `rows.last.children`; `table` close pops the `_TableElement` and passes it to `_buildTable`.

`_buildTableCell` produces `TableCell > Padding(cellPadding) > DefaultTextStyle(cellStyle, textAlign) > Wrap(alignment, children)`. Cell padding and style switch on `isHeader` (falling back from `tableHeadCellsPadding`/`tableHead` to `tableCellsPadding`/`tableBody`). The `Wrap` alignment is mapped from the cell's `TextAlign` (left→start, center→center, right→end). Blank cells are handled upstream: `visitElementBefore` injects an empty `md.Text('')` child when the parser emits a `td` with no children.

Sources: [builder.dart](lib/src/builder.dart#L244-L267), [builder.dart](lib/src/builder.dart#L521-L542), [builder.dart](lib/src/builder.dart#L683-L710)

## Table Construction and the Column-Width Scroll Decision

`_buildTable` assembles a Flutter `Table` with `defaultColumnWidth: styleSheet.tableColumnWidth!`, `defaultVerticalAlignment: styleSheet.tableVerticalAlignment`, `border: styleSheet.tableBorder`, and the accumulated rows. If `tableBorder.borderRadius` is non-null, the table is wrapped in a `ClipRRect` to clip to the rounded corners.

The scroll behavior is decided in `visitElementAfter` for the `table` tag, not in `_buildTable` itself, and hinges on the **runtime type** of `tableColumnWidth`:

| `tableColumnWidth` type | Layout consequence |
|---|---|
| `FixedColumnWidth` | Wrapped in horizontal `SingleChildScrollView` + `Scrollbar`; table overflows and scrolls |
| `IntrinsicColumnWidth` | Wrapped in horizontal `SingleChildScrollView` + `Scrollbar`; table sizes to intrinsic content and scrolls |
| `FlexColumnWidth` (default) or any other `TableColumnWidth` | No scroll wrapper; table flexes to available width |

The scroll wrapper is built through `_ScrollControllerBuilder`, a small `StatefulWidget` that owns and disposes a `ScrollController`, applies `styleSheet.tablePadding`, and honors `styleSheet.tableScrollbarThumbVisibility`. The default `FlexColumnWidth()` from both the Material and Cupertino theme-derived stylesheets means tables normally fill available width without scrolling; opting into `FixedColumnWidth` is the documented way to get a horizontally scrollable table.

Sources: [builder.dart](lib/src/builder.dart#L447-L466), [builder.dart](lib/src/builder.dart#L584-L599), [builder.dart](lib/src/builder.dart#L1016-L1041), [style_sheet.dart](lib/src/style_sheet.dart#L199-L203), [test/table_test.dart](test/table_test.dart#L76-L88)

## List Item Layout and `fitContent` Propagation

List items receive bespoke layout in `visitElementAfter` for the `li` tag. The block child (the item's content) is wrapped in a `Row` whose first child is a fixed-width `SizedBox` of `styleSheet.listIndent + listBulletPadding.left + listBulletPadding.right` containing the bullet (from `_buildBullet` or `_buildCheckbox`), and whose second child is a `Flexible` wrapping the content. The `Flexible.fit` is `FlexFit.loose` when `fitContent` is true and `FlexFit.tight` otherwise; the `Row`'s `crossAxisAlignment` is `CrossAxisAlignment.baseline` (with `textBaseline: TextBaseline.alphabetic`) by default, or `CrossAxisAlignment.start` when `listItemCrossAxisAlignment` is `start` — the latter documented as the mode that supports intrinsic height measurements at the cost of bullet alignment in some scenarios.

`fitContent` itself is the single flag that propagates from the public widget through `MarkdownBuilder` into three places: the inner block `Column`'s `crossAxisAlignment` (`start` vs `stretch`), the list item `Flexible.fit`, and the outer `MarkdownBody` `Column`'s `crossAxisAlignment`. `MarkdownBody` defaults it to `true` (minimum width), while `Markdown` and the base `MarkdownWidget` default it to `false` (maximum width).

Sources: [builder.dart](lib/src/builder.dart#L416-L446), [widget.dart](lib/src/widget.dart#L488-L497), [test/list_test.dart](test/list_test.dart#L179-L200)

## Root Consumption: From Block List to Scrollable

`build()` returns `_blocks.single.children` — a flat `List<Widget>` of top-level block widgets with `SizedBox` spacers already interleaved. `_MarkdownWidgetState._parseMarkdown` stores this list in `_children`, and `build()` delegates to the concrete widget's `build(context, children)`. `MarkdownBody` emits the list directly if it has exactly one child and `shrinkWrap` is true, otherwise a `Column` with `mainAxisSize` driven by `shrinkWrap`. `Markdown` emits a `ListView` (with `padding`, `controller`, `physics`, `shrinkWrap`) unless `noScroll` is true, in which case it wraps each child in the configured `Padding` and returns a plain `Column` for embedding inside an existing scroll view.

Sources: [widget.dart](lib/src/widget.dart#L406-L442), [widget.dart](lib/src/widget.dart#L488-L497), [widget.dart](lib/src/widget.dart#L564-L580)

## Architectural Summary

The layout mechanics reduce to three orthogonal concerns composed by one visitor: **vertical rhythm** (block lane + `blockSpacing` injection), **horizontal inline flow** (inline lane + `Wrap` flushing + span merging), and **tabular grid** (table lane + `Table` + conditional scroll). The `StrutStyle` normalization in `_buildRichText` and the deferred alignment in `_mergeInlineChildren` are the two cross-cutting corrections that keep the three lanes visually coherent despite their independent construction.

For the upstream stages that feed this pipeline, see [Widget Layer and State Lifecycle Management](6-widget-layer-and-state-lifecycle-management) and [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction). For the style tokens consumed throughout (`blockSpacing`, `tableColumnWidth`, `listIndent`, per-tag align/padding), see [MarkdownStyleSheet Construction, Copying, and Merging](10-markdownstylesheet-construction-copying-and-merging). For extending the block/inline classification via custom builders, see [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders).