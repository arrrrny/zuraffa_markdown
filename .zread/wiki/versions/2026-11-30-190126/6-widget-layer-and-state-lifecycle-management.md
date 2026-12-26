The public surface of Zuraffa Markdown is deliberately small: an abstract `MarkdownWidget` base class and two concrete renderers, `MarkdownBody` and `Markdown`. Everything a developer touches at the widget layer funnels through a single `StatefulWidget` state object that owns parsing, gesture-recognizer bookkeeping, and the handoff to the AST builder. This page isolates that widget-and-state layer — how the state object is driven by Flutter's lifecycle, how it delegates the actual widget construction, and how the two concrete subclasses differ only in their final `build` composition. The mechanics of AST traversal and the layout of blocks are covered separately in [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction) and [Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics).

Sources: [zuraffa_markdown.dart](lib/zuraffa_markdown.dart#L8-L10), [widget.dart](lib/src/widget.dart#L189-L199)

## The Widget Class Hierarchy

`MarkdownWidget` is an `abstract class` extending `StatefulWidget`. It carries every configuration knob — the raw `data` string, `selectable`, `styleSheet`, syntax extensions, and the various custom builders — but it deliberately does **not** implement `build` itself. Instead it declares an abstract, `@protected` `build(BuildContext, List<Widget>?)` that receives the already-parsed children, forcing each concrete subclass to decide only how those children are arranged. The base `createState` returns a single shared `_MarkdownWidgetState`, so both concrete widgets share identical parsing and lifecycle behavior.

The two concrete subclasses diverge solely in their `build` override. `MarkdownBody` produces a non-scrolling `Column` (or collapses to a single child when `shrinkWrap` is set), while `Markdown` produces a scrolling `ListView` (or a padded `Column` when `noScroll` is set). This is a clean **template method pattern**: the base owns the algorithm (parse → build children → delegate composition), and subclasses fill in the terminal composition step.

Sources: [widget.dart](lib/src/widget.dart#L199-L226), [widget.dart](lib/src/widget.dart#L336-L343)

```mermaid
classDiagram
    class StatefulWidget
    class MarkdownWidget {
        <<abstract>>
        +String data
        +bool selectable
        +MarkdownStyleSheet? styleSheet
        +build(context, children)*
        +createState() _MarkdownWidgetState
    }
    class MarkdownBody {
        +bool shrinkWrap
        +build(context, children) Column
    }
    class Markdown {
        +EdgeInsets padding
        +ScrollController? controller
        +bool noScroll
        +build(context, children) ListView
    }
    class _MarkdownWidgetState {
        -List~Widget~ _children
        -List~GestureRecognizer~ _recognizers
        +didChangeDependencies()
        +didUpdateWidget()
        +dispose()
        -_parseMarkdown()
    }
    StatefulWidget <|-- MarkdownWidget
    MarkdownWidget <|-- MarkdownBody
    MarkdownWidget <|-- Markdown
    MarkdownWidget --> _MarkdownWidgetState : createState
    _MarkdownWidgetState ..|> MarkdownBuilderDelegate
```

Sources: [widget.dart](lib/src/widget.dart#L341-L345), [widget.dart](lib/src/widget.dart#L454-L581)

## State Ownership and the Parse Cycle

`_MarkdownWidgetState` holds exactly two pieces of mutable state: `_children`, the list of widgets produced from the AST, and `_recognizers`, a running list of `GestureRecognizer` objects created for links. The state object implements `MarkdownBuilderDelegate`, which is the contract the builder uses to call back into the widget layer for context access, link recognizer creation, and code text formatting. This keeps the builder decoupled from Flutter's `State` while still letting it request platform-aware resources.

Parsing is centralized in `_parseMarkdown`, and it is invoked from two lifecycle hooks. `didChangeDependencies` calls it on first mount (and whenever inherited dependencies such as `MediaQuery` change), while `didUpdateWidget` calls it only when the incoming `data` or `styleSheet` differs from the previous widget. This means a parent rebuild that keeps the same markdown and stylesheet does **not** re-parse — an important performance characteristic. On teardown, `dispose` releases every gesture recognizer before calling `super.dispose`, preventing leaked tap handlers.

Sources: [widget.dart](lib/src/widget.dart#L345-L367), [builder.dart](lib/src/builder.dart#L76-L94)

| Lifecycle Hook | Trigger | Action |
| --- | --- | --- |
| `didChangeDependencies` | First mount / inherited dependency change | Full `_parseMarkdown` |
| `didUpdateWidget` | `data` or `styleSheet` changed | Conditional `_parseMarkdown` |
| `dispose` | Widget removed from tree | `_disposeRecognizers` then `super.dispose` |

Sources: [widget.dart](lib/src/widget.dart#L349-L367)

## Inside `_parseMarkdown`: Recognizer Hygiene and Delegation

Each parse cycle begins by disposing any recognizers left over from the previous parse, guaranteeing that stale gesture handlers never accumulate. It then resolves the effective stylesheet by merging a platform-derived fallback (`kFallbackStyle`) with the user-supplied `styleSheet`, constructs a `md.Document` from the configured syntaxes and extension set, splits the raw `data` into lines, and parses those lines into AST nodes. Finally it instantiates a fresh `MarkdownBuilder` — passing `this` as the delegate — and stores the resulting widget list in `_children`. The builder construction is where the widget layer hands control to the traversal layer.

The `kFallbackStyle` function is resolved through a **conditional import**: `_functions_io.dart` on native platforms and `_functions_web.dart` on the web, selected by the `if (dart.library.js_interop)` guard. This lets the same widget code pick a platform-appropriate base theme without runtime branching in the widget file itself.

Sources: [widget.dart](lib/src/widget.dart#L369-L407), [widget.dart](lib/src/widget.dart#L13), [_functions_io.dart](lib/src/_functions_io.dart#L69-L86)

```mermaid
flowchart TD
    A[didChangeDependencies / didUpdateWidget] --> B{data or styleSheet changed?}
    B -- no --> Z[skip parse]
    B -- yes --> C[_disposeRecognizers]
    C --> D[Resolve kFallbackStyle + merge styleSheet]
    D --> E[Build md.Document from syntaxes]
    E --> F[LineSplitter + parseLines to AST]
    F --> G[new MarkdownBuilder delegate=this]
    G --> H[_children = builder.build astNodes]
    H --> I[build delegates to subclass composition]
```

Sources: [widget.dart](lib/src/widget.dart#L355-L407), [widget.dart](lib/src/widget.dart#L441-L443)

## The Delegate Contract and Recognizer Lifecycle

The state object satisfies `MarkdownBuilderDelegate` with three members. `createLink` builds a `TapGestureRecognizer`, wires its `onTap` to the user's `onTapLink` callback, registers it in `_recognizers`, and returns it so the builder can attach it to inline link text. `formatText` strips a trailing newline and either delegates to the user's `syntaxHighlighter` or falls back to the `styleSheet.code` style. The `context` getter (inherited from `State`) is exposed so element builders can read inherited widgets during traversal.

Because recognizers are created during parsing but must outlive a single build, the state object owns their disposal in two places: `_disposeRecognizers` is called at the start of every parse and again in `dispose`. This dual cleanup is the crux of the lifecycle contract — recognizers are cheap to create but must be explicitly released to avoid native resource leaks, and the widget layer is the single owner responsible for that balance.

Sources: [widget.dart](lib/src/widget.dart#L409-L439), [builder.dart](lib/src/builder.dart#L85-L93)

## Composition Differences Between the Concrete Widgets

Once `_children` is populated, the base `build` simply forwards to the subclass: `widget.build(context, _children)`. `MarkdownBody` optimizes the common single-child case by returning that child directly when `shrinkWrap` is true, otherwise wrapping children in a `Column` whose `mainAxisSize` and `crossAxisAlignment` are driven by `shrinkWrap` and `fitContent`. `Markdown` instead wraps children in a `ListView` with configurable `padding`, `controller`, and `physics`, or — when `noScroll` is true — wraps each child in `Padding` inside a plain `Column` for use within an already-scrolling parent.

Sources: [widget.dart](lib/src/widget.dart#L441-L443), [widget.dart](lib/src/widget.dart#L487-L497), [widget.dart](lib/src/widget.dart#L564-L580)

| Aspect | `MarkdownBody` | `Markdown` |
| --- | --- | --- |
| Scrolling | No (`Column`) | Yes (`ListView`), unless `noScroll` |
| Size behavior | `shrinkWrap` (default true) | `shrinkWrap` (default false) |
| Padding | None | `EdgeInsets.all(16.0)` default |
| Extra controls | `fitContent` | `controller`, `physics`, `noScroll` |

Sources: [widget.dart](lib/src/widget.dart#L454-L498), [widget.dart](lib/src/widget.dart#L509-L581)

## Where to Go Next

Having established how the widget layer owns state and delegates construction, continue to [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction) to see how `MarkdownBuilder` walks the parsed nodes, then to [Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics) for how the produced widgets are arranged. For the resolution of the fallback stylesheet and theme families referenced here, see [Theme Family Detection across material_ui and SDK Themes](9-theme-family-detection-across-material_ui-and-sdk-themes). To understand the two concrete renderers from a usage standpoint, revisit [Choosing the Right Rendering Widget](3-choosing-the-right-rendering-widget).