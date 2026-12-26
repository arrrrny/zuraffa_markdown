This page dissects the transformation layer that sits between a parsed Markdown Abstract Syntax Tree and a fully realized Flutter widget tree. Where the [Widget Layer and State Lifecycle Management](6-widget-layer-and-state-lifecycle-management) page covers *when* parsing happens, this page covers *how* each AST node becomes a concrete widget. The subject is `MarkdownBuilder`, a `md.NodeVisitor` implementation that walks the tree in a single depth-first pass, accumulating block, table, and inline context on internal stacks, and emitting widgets through a delegate-controlled construction protocol. Understanding this layer is prerequisite to the layout mechanics detailed in [Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics) and the extension hooks in [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders).

Sources: [builder.dart](lib/src/builder.dart#L96-L119), [widget.dart](lib/src/widget.dart#L369-L407)

## The Visitor Contract and Entry Point

The construction layer is built on the **Visitor pattern**: `MarkdownBuilder` declares `implements md.NodeVisitor` and supplies three callbacks — `visitElementBefore`, `visitText`, and `visitElementAfter` — that the `markdown` package invokes as it walks the tree. Traversal is not driven by the builder itself but by each node's `accept(this)` method. The `build` method seeds a single root `_BlockElement(null)`, then loops over the top-level AST nodes calling `node.accept(this)`, which recursively descends into children and fires the visitor callbacks in a strict pre-order (before), leaf (text), post-order (after) sequence. This means the builder never recurses manually; it reacts to a stream of enter/exit events while maintaining its own state.

The entry point is `_MarkdownWidgetState._parseMarkdown`, which parses source lines into `List<md.Node> astNodes` via `md.Document.parseLines`, instantiates a `MarkdownBuilder` with all configuration (style sheet, builders, image directory, selection flags), and calls `builder.build(astNodes)` to obtain the child widget list. The builder is constructed fresh on each parse, so all internal stacks begin empty and are cleared defensively at the top of `build`.

Sources: [builder.dart](lib/src/builder.dart#L101-L217), [widget.dart](lib/src/widget.dart#L382-L406)

## Accumulator State: Stacks over Recursion

Because traversal is event-driven rather than recursive, `MarkdownBuilder` reconstructs hierarchy using a set of **accumulator stacks**. Each stack models one dimension of the tree currently being assembled. The `_blocks` stack holds `_BlockElement` frames (each owning a `List<Widget> children` and a `nextListIndex` counter); `_inlines` holds `_InlineElement` frames (each carrying a merged `TextStyle` and inline children); `_tables` holds `_TableElement` frames accumulating `TableRow`s; `_listIndents` tracks nested list depth; and `_linkHandlers` holds the gesture recognizers for open `a` elements. Scalar fields `_currentBlockTag`, `_lastVisitedTag`, and the `_isInBlockquote` flag carry transient context between callbacks.

The invariant `assert(_blocks.length == 1)` at the top of each node iteration enforces that block frames are always balanced — every `visitElementBefore` that pushes a block must be matched by a `visitElementAfter` that pops it. On completion, `build` asserts that `_tables`, `_inlines` are empty and `_isInBlockquote` is false, guaranteeing no context leaked, then returns `_blocks.single.children` as the final widget list.

Sources: [builder.dart](lib/src/builder.dart#L40-L74), [builder.dart](lib/src/builder.dart#L178-L217)

The following diagram depicts the accumulator relationship and the direction of data flow during a single traversal pass:

```mermaid
graph TD
    AST["md.Node tree"] -->|"node.accept(this)"| VIS["MarkdownBuilder (NodeVisitor)"]
    VIS -->|"enter element"| BEFORE["visitElementBefore"]
    VIS -->|"text leaf"| TEXT["visitText"]
    VIS -->|"exit element"| AFTER["visitElementAfter"]
    BEFORE -->|"push"| BLOCKS["_blocks stack"]
    BEFORE -->|"push"| INLINES["_inlines stack"]
    BEFORE -->|"push"| TABLES["_tables stack"]
    TEXT -->|"add child"| INLINES
    AFTER -->|"pop + wrap"| BLOCKS
    AFTER -->|"merge into parent"| INLINES
    AFTER -->|"pop rows"| TABLES
    BLOCKS -->|"single.children"| OUT["List&lt;Widget&gt;"]
```

## Block versus Inline Classification

The pivotal decision in `visitElementBefore` is whether the current tag is a **block** or an **inline** element, because this determines which stack receives a new frame. Classification uses `_isBlockTag`, backed by the `_kBlockTags` constant list (`p`, `h1`–`h6`, `li`, `blockquote`, `pre`, `ol`, `ul`, `hr`, `table`, `thead`, `tbody`, `tr`, `section`). A tag also counts as block if a registered custom `MarkdownElementBuilder` reports `isBlockElement() == true`; `build` augments `_kBlockTags` with those custom keys up front so classification stays consistent throughout the pass.

For block tags, the builder first flushes any pending inline content via `_addAnonymousBlockIfNeeded`, then handles structural bookkeeping — pushing list indents and parsing the `start` attribute for ordered lists, toggling the blockquote flag, creating a `_TableElement` for `table`, and appending a decorated `TableRow` for `tr` (with header/even/odd decoration selection). It then pushes a fresh `_BlockElement`. For inline tags, it registers a link recognizer for `a` elements (unless a custom builder overrides `a`), ensures a parent inline frame exists, patches empty `td` cells with an empty text node, and pushes an `_InlineElement` whose style is the parent style merged with the tag's style from the style sheet.

Sources: [builder.dart](lib/src/builder.dart#L13-L38), [builder.dart](lib/src/builder.dart#L219-L301), [builder.dart](lib/src/builder.dart#L198-L202)

## Text Node Construction

`visitText` converts a leaf text node into a rich-text widget and appends it to the current inline frame. It first guards against text directly under the root (a null block tag), then normalizes whitespace through a local `trimText` function that strips leading spaces after `ul`/`ol`/`li`/`p`/`br` and collapses soft line breaks per the GFM specification — unless `softLineBreak` is enabled. Three construction paths exist: a registered custom builder for the current block tag takes precedence; a `pre` block wraps the code in a horizontally scrollable `Scrollbar` via `_ScrollControllerBuilder` and formats it through the delegate's `formatText`; otherwise a `TextSpan` is built carrying the inline style and, when present, the last link recognizer. All paths funnel through `_buildRichText`, which chooses `SelectableText.rich` or `Text.rich` based on the `selectable` flag and applies a `StrutStyle` derived from the base style to keep line heights consistent across mixed font weights.

Sources: [builder.dart](lib/src/builder.dart#L310-L380), [builder.dart](lib/src/builder.dart#L974-L1013)

## Post-Order Element Finalization and Widget Wrapping

`visitElementAfter` is where abstract frames become concrete widgets. For block tags it pops the completed `_BlockElement`, computes a `defaultChild` (a `Column` of accumulated children, or a `SizedBox` when empty), and gives a registered builder's `visitElementAfterWithContext` the first chance to supply a replacement widget. It then applies tag-specific wrapping: `li` items are combined with a bullet or checkbox into a `Row` with a fixed-width bullet column; `table` becomes a `Table` (optionally horizontally scrollable when column widths are fixed/intrinsic); `blockquote` is wrapped in a `DecoratedBox` with padding; `pre` gets a `Container` with the codeblock decoration; and `hr` becomes a decorated `Container`. The finalized child is added to its parent block via `_addBlockChild`, which inserts `blockSpacing` separators between siblings.

For inline tags it pops the current `_InlineElement`, applies any registered padding, and dispatches to a custom builder, or handles `img` (image widget), `br` (newline span), `th`/`td` (table cell with alignment resolution), `a` (recognizer cleanup), and `sup` (superscript font feature). The element's children are then merged into the parent inline frame. The method closes by resetting `_currentBlockTag` and recording `_lastVisitedTag`.

Sources: [builder.dart](lib/src/builder.dart#L382-L582), [builder.dart](lib/src/builder.dart#L731-L738)

The table below summarizes the tag-specific finalization actions performed in `visitElementAfter`:

| Tag | Classification | Finalization Action |
|-----|----------------|---------------------|
| `li` | Block | Wrap content in `Row` with bullet/checkbox column |
| `table` | Block | Build `Table`, optionally scroll-wrap |
| `blockquote` | Block | Wrap in `DecoratedBox` + `Padding` |
| `pre` | Block | Wrap in decorated `Container` |
| `hr` | Block | Wrap in decorated `Container` |
| `img` | Inline | Append image widget (with optional link tap) |
| `br` | Inline | Append newline `TextSpan` |
| `th`/`td` | Inline | Build aligned `TableCell`, add to current row |
| `a` | Inline | Remove trailing link recognizer |
| `sup` | Inline | Rewrite span with superscript font features |

Sources: [builder.dart](lib/src/builder.dart#L413-L572)

## Inline Merging and Anonymous Block Flushing

Two helper routines reconcile the flat inline stream with the block hierarchy. `_addAnonymousBlockIfNeeded` fires whenever a block boundary is reached while inline content is pending: it takes the single `_inlines` frame, merges its children through `_mergeInlineChildren`, wraps them in a `Wrap` with alignment and padding derived from `_currentBlockTag`, and adds the result as a block child before clearing the inline stack. `_mergeInlineChildren` walks the child list, extracts `InlineSpan`s from text-bearing widgets (`Text`, `SelectableText`, `RichText`), flattens nested spans via `_getInlineSpansFromSpan`, and coalesces adjacent spans with identical style/recognizer/semantics through `_mergeSimilarTextSpans`. This merging is also the last opportunity to enforce table column `TextAlign`, since alignment is discovered only after text widgets exist.

Sources: [builder.dart](lib/src/builder.dart#L720-L776), [builder.dart](lib/src/builder.dart#L778-L859), [builder.dart](lib/src/builder.dart#L931-L972)

## The Delegate and Extension Seams

Construction is decoupled from behavior through the `MarkdownBuilderDelegate` interface, implemented by `_MarkdownWidgetState`. The delegate supplies the `BuildContext`, creates link `GestureRecognizer`s via `createLink`, and formats code text via `formatText` (which routes through an optional syntax highlighter). Widget construction itself is parameterized by injectable builders: `builders` (a `Map<String, MarkdownElementBuilder>`) and `paddingBuilders` (a `Map<String, MarkdownPaddingBuilder>`) intercept elements by tag at both the before and after phases, while `imageBuilder`, `checkboxBuilder`, and `bulletBuilder` override the default image, checkbox, and bullet widgets. These seams are the primary subject of [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders) and [Custom Markdown Syntaxes and Extension Sets](11-custom-markdown-syntaxes-and-extension-sets).

Sources: [widget.dart](lib/src/widget.dart#L76-L94), [widget.dart](lib/src/widget.dart#L88-L136), [widget.dart](lib/src/widget.dart#L420-L439), [widget.dart](lib/src/widget.dart#L605-L613), [builder.dart](lib/src/builder.dart#L601-L681)

## Traversal Lifecycle Summary

The complete lifecycle of a single node visit proceeds in a fixed order that the diagram below traces. A node's `accept` triggers `visitElementBefore` (which classifies and pushes context), then either `visitText` for each text child or recursive descent into element children, then `visitElementAfter` (which pops context, wraps, and merges). This event ordering is what allows the builder to remain stateless with respect to recursion depth — hierarchy is entirely reconstructed from the balanced push/pop of the accumulator stacks.

```mermaid
sequenceDiagram
    participant Widget as _MarkdownWidgetState
    participant Builder as MarkdownBuilder
    participant Node as md.Node
    Widget->>Builder: build(astNodes)
    Builder->>Builder: seed _blocks root, clear stacks
    loop each top-level node
        Node->>Builder: accept(this)
        Builder->>Builder: visitElementBefore (classify + push)
        alt element with children
            Node->>Builder: recurse children (accept)
        else text leaf
            Node->>Builder: visitText (build rich text)
        end
        Builder->>Builder: visitElementAfter (pop + wrap + merge)
    end
    Builder->>Builder: _addAnonymousBlockIfNeeded
    Builder-->>Widget: List<Widget> (root children)
```

Sources: [builder.dart](lib/src/builder.dart#L190-L217), [builder.dart](lib/src/builder.dart#L219-L301), [builder.dart](lib/src/builder.dart#L382-L582)

## Where to Go Next

Having traced how the AST becomes widgets, continue to [Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics) for the `Wrap`, `Column`, `Row`, and `Table` layout behavior that governs how these constructed widgets are arranged on screen. To understand the style resolution that feeds every `_InlineElement` and block decoration, read [MarkdownStyleSheet Construction, Copying, and Merging](10-markdownstylesheet-construction-copying-and-merging). For the hooks that let you inject custom widgets into this pipeline, proceed to [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders).