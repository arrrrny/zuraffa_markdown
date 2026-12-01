This page is the entry point to the `zuraffa_markdown` wiki. It explains **what the package is**, **the shape of its public API**, and **how a Markdown string becomes a rendered Flutter widget tree** — at a level of detail appropriate for a beginner. It deliberately stops short of the mechanics covered in the Deep Dive pages; instead it gives you the mental model and a reading path so those pages land in context. By the end you should understand the package's lineage, its three source layers, the two concrete widgets you will actually use, and where to go next.

Sources: [zuraffa_markdown.dart](lib/zuraffa_markdown.dart#L1-L11), [pubspec.yaml](pubspec.yaml#L1-L9)

## What This Package Is
`zuraffa_markdown` renders Markdown — a lightweight plain-text markup language — into a Flutter widget containing a rich text representation. It is built on top of the Dart [`markdown`](https://pub.dev/packages/markdown) package, which parses the source text into an abstract syntax tree (AST) whose nodes are an HTML-like representation of the document; `zuraffa_markdown` then walks that tree and emits Flutter widgets. The package defaults to **GitHub Flavored Markdown**, so headings, bold/italic, strikethrough, blockquotes, lists, tables, task lists, fenced and inline code, links, images, footnotes, and emoji all work out of the box.

The project is a **fork with a specific purpose**. It descends from Google's original `flutter_markdown`, continued as `flutter_markdown_plus`, and is now maintained by Zuraffa. The fork exists to fix one blocking defect: it renders correctly inside an application built on [`material_ui`](https://pub.dev/packages/material_ui) — the Flutter team's replacement for the SDK's bundled Material library, which Flutter 3.47 deprecated. The public API is otherwise unchanged from `flutter_markdown_plus`, so migration is a dependency-and-import swap. The current release is **7.6.2**, requiring **Dart ^3.13.0** and **Flutter ≥ 3.47.0**.

Sources: [README.md](README.md#L4-L16), [README.md](README.md#L75-L90), [pubspec.yaml](pubspec.yaml#L9-L22), [CHANGELOG.md](CHANGELOG.md#L1-L16)

## Architecture at a Glance
The package is organized into **three cooperating source layers** plus a thin public barrel file. The barrel re-exports everything, so a single import exposes the whole API. The diagram below shows the data flow from a raw Markdown string to a rendered widget tree; each box maps to a file you will meet repeatedly.

```mermaid
flowchart TD
    A["Markdown string (data)"] --> B["MarkdownWidget<br/>(abstract StatefulWidget)<br/>widget.dart"]
    B --> C["_MarkdownWidgetState<br/>didChangeDependencies / didUpdateWidget"]
    C --> D["md.Document.parseLines<br/>(markdown package)"]
    D --> E["AST nodes (md.Node)"]
    E --> F["MarkdownBuilder<br/>implements md.NodeVisitor<br/>builder.dart"]
    G["kFallbackStyle + styleSheet.merge<br/>_functions_io / _functions_web"] --> F
    H["MarkdownStyleSheet<br/>style_sheet.dart"] --> G
    F --> I["List of Widgets"]
    I --> J["MarkdownBody.build<br/>(Column)"]
    I --> K["Markdown.build<br/>(ListView or noScroll Column)"]
```

The state object is the orchestrator: on first build and whenever the `data` or `styleSheet` changes, it resolves a fallback style sheet, parses the Markdown into an AST, hands the nodes to a `MarkdownBuilder`, and stores the resulting widget list. The concrete subclass then decides how to arrange that list — as a scrolling `ListView`, a shrink-wrapped `Column`, or a non-scrolling `Column`. Sources: [widget.dart](lib/src/widget.dart#L345-L407), [builder.dart](lib/src/builder.dart#L101-L217), [_functions_io.dart](lib/src/_functions_io.dart#L69-L107)

## The Widget Layer and State Lifecycle
`MarkdownWidget` is an **abstract `StatefulWidget`** that carries the entire configuration surface — `data`, `selectable`, `styleSheet`, `styleSheetTheme`, `onTapLink`, `onSelectionChanged`, custom `builders`, `paddingBuilders`, image/checkbox/bullet builders, and the `extensionSet`. Subclasses only implement `build(context, children)` to arrange the parsed children. The single `_MarkdownWidgetState` both drives parsing and **implements `MarkdownBuilderDelegate`**, meaning it supplies the link gesture recognizers and code-formatting logic that the builder calls back into. This is why link taps and syntax highlighting are wired without the builder needing to know about your app.

Two concrete widgets ship today. `MarkdownBody` is the non-scrolling option: it sizes itself to its content (via `shrinkWrap`, default `true`) and is meant for embedding inside your own layout. `Markdown` is the standalone scrolling option: it wraps the children in a `ListView` with configurable `padding`, `controller`, and `physics`, and a `noScroll` flag that instead renders a plain `Column` for use inside an existing scroll view. (The README also names a `MarkdownRaw` widget; the current source exposes only these two concrete subclasses over the shared base.)

| Widget | Base | Layout | Use it when |
| --- | --- | --- | --- |
| `Markdown` | `MarkdownWidget` | `ListView` (or `Column` if `noScroll`) | You want a standalone, scrollable view with padding. |
| `MarkdownBody` | `MarkdownWidget` | `Column` (`shrinkWrap` default `true`) | You want to embed rendered Markdown inside your own layout. |

Sources: [widget.dart](lib/src/widget.dart#L199-L343), [widget.dart](lib/src/widget.dart#L454-L498), [widget.dart](lib/src/widget.dart#L509-L581), [README.md](README.md#L186-L196)

## Styling and Dual Theme Resolution
Styling flows through `MarkdownStyleSheet`, a value object that maps each Markdown tag (`p`, `h1`…`h6`, `code`, `blockquote`, `table*`, `hr`, etc.) to a `TextStyle` plus padding/alignment/decoration. It exposes factory constructors for each theme family — `fromTheme` / `fromSdkTheme` (Material) and `fromCupertinoTheme` / `fromSdkCupertinoTheme` — and supports `copyWith` for per-field overrides and `merge` for layering a user sheet on top of the fallback. The fallback itself is chosen by `kFallbackStyle`, which is **platform-conditional**: the IO variant uses `dart:io` `Platform` checks, while the web variant reads `window.navigator.userAgent` via `dart:js_interop`.

The fork's defining feature lives here. Because `material_ui`'s `Theme.of` returns its own built-in fallback when no `material_ui` ancestor exists, a simple null check cannot distinguish theme families. The resolver therefore inspects the widget tree: if an **SDK `Theme` ancestor** is present it uses `fromSdkTheme`; otherwise it uses `material_ui`'s `Theme.of` via `fromTheme`. This lets a single app mix families — a `material_ui` subtree resolves the fork family, an SDK `MaterialApp` subtree keeps the SDK family.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L109-L240), [style_sheet.dart](lib/src/style_sheet.dart#L445-L600), [_functions_io.dart](lib/src/_functions_io.dart#L69-L107), [_functions_web.dart](lib/src/_functions_web.dart#L73-L105)

## Extensibility Surface
The package is designed to be extended without forking it. Four extension points are threaded from the widget down through the builder: **custom syntaxes** (`blockSyntaxes`, `inlineSyntaxes`, and an `extensionSet` that defaults to `md.ExtensionSet.gitHubFlavored`), **custom element builders** (`builders`, keyed by tag, implementing `MarkdownElementBuilder`), **custom padding builders** (`paddingBuilders`, implementing `MarkdownPaddingBuilder`), and **custom image / checkbox / bullet builders** (`imageBuilder`, `checkboxBuilder`, `bulletBuilder`). The builder consults these maps during traversal, which is how a new tag can be rendered as a first-class widget.

Sources: [widget.dart](lib/src/widget.dart#L273-L317), [widget.dart](lib/src/widget.dart#L89-L120), [builder.dart](lib/src/builder.dart#L219-L240), [widget.dart](lib/src/widget.dart#L605-L613)

## Project Structure
The repository separates the **library** (what you import), a runnable **example app**, a **test suite**, and **release tooling**. The library is intentionally small — four files under `lib/src` plus the barrel — while the example and tests carry the breadth.

```
zuraffa_markdown/
├── lib/
│   ├── zuraffa_markdown.dart      # public barrel: exports the three src files
│   └── src/
│       ├── widget.dart            # MarkdownWidget base + Markdown / MarkdownBody
│       ├── builder.dart           # MarkdownBuilder (md.NodeVisitor) → widget tree
│       ├── style_sheet.dart       # MarkdownStyleSheet + theme factories
│       ├── _functions_io.dart     # IO: image builder + kFallbackStyle (dart:io)
│       └── _functions_web.dart    # Web: image builder + kFallbackStyle (js_interop)
├── example/                       # runnable demo app (demos/, screens/, shared/)
├── test/                          # 29 test files + golden/image assets
├── scripts/                       # format.sh, integration_test.sh
├── .github/workflows/             # flutter.yaml (CI), publish.yaml (tag-triggered)
├── doc/issue-triage.md            # inherited upstream issue triage
└── pubspec.yaml                   # metadata, deps, screenshots
```

Sources: [zuraffa_markdown.dart](lib/zuraffa_markdown.dart#L8-L10), [pubspec.yaml](pubspec.yaml#L1-L48), [main.dart](example/lib/main.dart#L59-L76)

## Feature Summary
The table below summarizes the rendering capabilities the package supports by default and the primary configuration knob for each. It is a map, not a tutorial — the linked Deep Dive and How-to pages cover each in depth.

| Capability | Default behavior | Primary knob |
| --- | --- | --- |
| GitHub Flavored Markdown | Headings, emphasis, strikethrough, blockquotes, lists, rules | `extensionSet` (defaults to `gitHubFlavored`) |
| Tables & task lists | Bordered tables, checkbox task items | `styleSheet` table fields, `checkboxBuilder` |
| Code blocks | Monospace, per-block horizontal scroll, selection | `syntaxHighlighter`, `styleSheet.code` |
| Links & images | Network / file / asset / data URIs; tap callback | `onTapLink`, `imageBuilder`, `imageDirectory` |
| Text selection | Optional, with change callback and toolbar | `selectable`, `onSelectionChanged`, `contextMenuBuilder` |
| Custom rendering | Tag-keyed element and padding builders | `builders`, `paddingBuilders` |
| Layout modes | Scroll, shrink-wrap, or embedded no-scroll | `Markdown` vs `MarkdownBody`, `noScroll` |

Sources: [README.md](README.md#L37-L49), [widget.dart](lib/src/widget.dart#L228-L334)

## Where to Go Next
Follow the catalog in order to build understanding incrementally. Start with **[Quick Start](2-quick-start)** to render your first Markdown and install the package, then read **[Choosing the Right Rendering Widget](3-choosing-the-right-rendering-widget)** to decide between `Markdown` and `MarkdownBody`. Next, **[Exploring the Example Application and Demos](4-exploring-the-example-application-and-demos)** shows the runnable demos, and **[Handling Links, Images, and Text Selection](5-handling-links-images-and-text-selection)** covers the interactive callbacks.

When you are ready to look under the hood, continue into the Deep Dive: **[Widget Layer and State Lifecycle Management](6-widget-layer-and-state-lifecycle-management)**, **[AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction)**, and **[Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics)**. For styling, read **[Theme Family Detection across material_ui and SDK Themes](9-theme-family-detection-across-material_ui-and-sdk-themes)** and **[MarkdownStyleSheet Construction, Copying, and Merging](10-markdownstylesheet-construction-copying-and-merging)**. To extend the renderer, see **[Custom Markdown Syntaxes and Extension Sets](11-custom-markdown-syntaxes-and-extension-sets)** and **[Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders)**. Finally, the engineering pages — **[Unit, Golden, and On-Device Integration Test Suites](13-unit-golden-and-on-device-integration-test-suites)**, **[Continuous Integration and Tag-Triggered Publishing](14-continuous-integration-and-tag-triggered-publishing)**, and **[Inherited Issue Backlog and Triage Status](15-inherited-issue-backlog-and-triage-status)** — cover quality and release.