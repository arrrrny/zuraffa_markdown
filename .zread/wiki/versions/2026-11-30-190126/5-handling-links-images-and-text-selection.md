Interactive content is where a Markdown renderer stops being a static text viewer and becomes a first-class application surface. In this package, three orthogonal concerns — **link taps**, **image rendering**, and **text selection** — are each modeled as a distinct pipeline that runs during AST traversal and terminates in a concrete Flutter widget or gesture recognizer. This page explains how each pipeline is wired, which parameters control it, and how the pieces interact when a single document mixes all three. The scope is deliberately practical: you will learn the callback signatures, the resolution rules for image sources, and the exact conditions under which selection is enabled, all verified against the implementation rather than inferred.

The three subsystems share a common architectural spine. The `MarkdownWidget` base class holds the public parameters and acts as the `MarkdownBuilderDelegate`, while `MarkdownBuilder` performs the actual AST-to-widget translation. The diagram below shows how a single parsed node fans out into the three handlers, each of which ultimately produces either a gesture recognizer attached to a `TextSpan` or a concrete widget inserted into the inline flow.

```mermaid
flowchart TD
    AST["Parsed md.Node (AST)"] --> Builder["MarkdownBuilder.visitElementBefore / visitText"]
    Builder -->|tag == 'a'| Link["delegate.createLink → TapGestureRecognizer"]
    Builder -->|tag == 'img'| Img["_buildImage → imageBuilder or kDefaultImageBuilder"]
    Builder -->|any text| Rich["_buildRichText"]
    Link --> Span["TextSpan.recognizer"]
    Img --> Flow["Inline widget in Wrap"]
    Rich -->|selectable == false| Text["Text.rich"]
    Rich -->|selectable == true| Sel["SelectableText.rich"]
    Span --> Text
    Sel --> Callbacks["onSelectionChanged / onTapText / contextMenuBuilder"]
```

Sources: [builder.dart](lib/src/builder.dart#L274-L298), [widget.dart](lib/src/widget.dart#L420-L430)

## Handling Link Taps

Links are the simplest of the three pipelines because they never produce a dedicated widget — they attach a **`TapGestureRecognizer`** to the `TextSpan` that carries the link's text. When the builder encounters an `a` element and no custom `a` builder is registered, it extracts the link's plain text, reads the `href` and `title` attributes, and asks the delegate for a recognizer via `createLink`. That recognizer is pushed onto an internal `_linkHandlers` stack so that subsequent text nodes within the same link inherit it, and it is popped when the closing `a` tag is visited.

The recognizer itself is created in the widget layer, where `createLink` instantiates a `TapGestureRecognizer` whose `onTap` invokes the user-supplied `onTapLink` callback with the link's `text`, `href`, and `title`. Every recognizer is retained in a `_recognizers` list so it can be disposed deterministically when the widget rebuilds, preventing the memory leaks that raw `TapGestureRecognizer` instances would otherwise cause.

| Parameter | Type | Purpose |
|-----------|------|---------|
| `onTapLink` | `MarkdownTapLinkCallback` | Receives `(text, href, title)` when a link is tapped |
| `createLink` (delegate) | `GestureRecognizer Function(...)` | Factory for the per-link recognizer |
| `_linkHandlers` | `List<GestureRecognizer>` | Stack ensuring nested text inherits the active link |

A subtle but important behavior: an image nested inside a link is also made tappable. Because `_buildImage` inspects the same `_linkHandlers` stack, an image wrapped in `[![alt](img)](href)` receives a `GestureDetector` that reuses the link recognizer's `onTap`, so both text and image links funnel through the single `onTapLink` callback.

Sources: [builder.dart](lib/src/builder.dart#L274-L284), [builder.dart](lib/src/builder.dart#L543-L546), [widget.dart](lib/src/widget.dart#L420-L430), [builder.dart](lib/src/builder.dart#L631-L636)

## Rendering Images

Images follow a more elaborate resolution path because a Markdown image source can be a network URL, a bundled resource, an inline `data:` URI, or a local file path that needs a base directory. The builder's `_buildImage` method first parses an optional `#widthxheight` fragment suffix (for example `![alt](url#50x50)`), then parses the remaining path into a `Uri`. If a custom `imageBuilder` was supplied it takes precedence; otherwise the platform-appropriate `kDefaultImageBuilder` is invoked.

The default builder is conditionally compiled: `_functions_io.dart` is used on native platforms and `_functions_web.dart` on the web, selected via a `dart.library.js_interop` conditional import. Both variants dispatch on the URI scheme, but they differ in how they resolve relative and file paths — the web variant joins paths with `p.join` and falls back to `Image.network`, while the IO variant constructs a `File.fromUri` and uses `Image.file`. The table below summarizes the scheme-to-widget mapping.

| URI scheme | Native (`_functions_io`) | Web (`_functions_web`) |
|------------|--------------------------|------------------------|
| `http` / `https` | `Image.network` | `Image.network` |
| `data:image/...` | `Image.memory` | `Image.memory` |
| `data:text/...` | `Text` (raw content) | `Text` (raw content) |
| `resource` | `Image.asset` | `Image.asset` |
| relative / file | `Image.file` (with `imageDirectory` prefix) | `Image.network` (joined path) |

Two configuration parameters govern this pipeline. `imageDirectory` supplies the base directory prepended to relative paths, and `imageBuilder` (`MarkdownImageBuilder`) fully overrides resolution when you need custom rendering such as placeholders or caching. All default image widgets share `kDefaultImageErrorWidgetBuilder`, which returns an empty `SizedBox` on failure, so a broken image degrades gracefully rather than throwing. Dimension parsing is intentionally lenient: malformed fragments like `#x50` or `#50x` yield a null for the unparseable dimension while preserving the valid one.

Sources: [builder.dart](lib/src/builder.dart#L601-L637), [_functions_io.dart](lib/src/_functions_io.dart#L26-L60), [_functions_web.dart](lib/src/_functions_web.dart#L27-L64), [image_test.dart](lib/src/../test/image_test.dart#L287-L307)

## Enabling Text Selection

Text selection is gated by a single boolean, `selectable`, which defaults to `false`. When false, `_buildRichText` emits a plain `Text.rich`; when true, it emits a `SelectableText.rich` instead. This is a per-text-block decision made at build time, which means a document with a header and a paragraph produces two independent `SelectableText` widgets rather than one continuous selection surface.

```mermaid
flowchart LR
    Q{"selectable == true?"} -->|No| TR["Text.rich"]
    Q -->|Yes| SR["SelectableText.rich"]
    SR --> OSC["onSelectionChanged(text, selection, cause)"]
    SR --> OT["onTapText()"]
    SR --> CM["contextMenuBuilder(context, state)"]
```

Three optional parameters refine the selectable experience. `onSelectionChanged` (`MarkdownOnSelectionChangedCallback`) fires with the full block text, the current `TextSelection`, and the `SelectionChangedCause`, letting you compute the highlighted substring via `selection.textInside(text)`. `onTapText` is a `VoidCallback` invoked when the selectable text is tapped. `contextMenuBuilder` customizes the selection toolbar and defaults to an `AdaptiveTextSelectionToolbar.editableText`; setting it to `null` suppresses the toolbar entirely.

A key compatibility guarantee is that selection still works when `selectable` is left at its default `false`, provided the Markdown is wrapped in a Flutter `SelectionArea`. In that mode the rendered `Text.rich` widgets participate in the ambient selection scope, and `SelectionArea.onSelectionChanged` reports the concatenated plain text across blocks. This makes the default configuration non-restrictive while `selectable: true` remains the opt-in path for per-block callbacks.

| Parameter | Default | Effect |
|-----------|---------|--------|
| `selectable` | `false` | Switches `Text.rich` → `SelectableText.rich` |
| `onSelectionChanged` | `null` | Per-block selection callback with full text + cause |
| `onTapText` | `null` | Tap handler on selectable blocks |
| `contextMenuBuilder` | Adaptive toolbar | Toolbar customization; `null` removes it |

Sources: [builder.dart](lib/src/builder.dart#L974-L1013), [widget.dart](lib/src/widget.dart#L231-L268), [selection_area_compatibility_test.dart](test/selection_area_compatibility_test.dart#L14-L41), [text_test.dart](test/text_test.dart#L200-L244)

## Choosing the Right Rendering Widget

All three interactive features are exposed identically on both concrete widgets, `Markdown` (scrolling) and `MarkdownBody` (non-scrolling), because both inherit the parameters from `MarkdownWidget`. The choice between them is orthogonal to interactivity and depends only on whether the content should scroll. The companion page [Choosing the Right Rendering Widget](3-choosing-the-right-rendering-widget) covers that decision in depth, while the table below confirms that the link, image, and selection parameters are uniformly available.

| Feature parameter | `Markdown` | `MarkdownBody` |
|-------------------|------------|----------------|
| `onTapLink` | ✓ | ✓ |
| `imageBuilder` / `imageDirectory` | ✓ | ✓ |
| `selectable` / `onSelectionChanged` / `onTapText` | ✓ | ✓ |

Sources: [widget.dart](lib/src/widget.dart#L454-L480), [widget.dart](lib/src/widget.dart#L509-L538)

## Where to Go Next

Having mastered the interactive surface, the natural progression is to understand the rendering machinery that produces these widgets in the first place. Continue to [Widget Layer and State Lifecycle Management](6-widget-layer-and-state-lifecycle-management) to see how recognizer disposal and rebuilds are orchestrated, then proceed to [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction) for the full visitor pattern. To customize how images and links are built beyond the callbacks shown here, the [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders) page is the authoritative reference.