This page is a decision guide. The package ships **two** concrete rendering widgets — `Markdown` and `MarkdownBody` — and they share the same parser, the same style sheet, and the same callback API; they differ only in *who owns the scrolling* and *how the widget sizes itself*. Picking the wrong one is the single most common beginner mistake, because it produces either a nested-scroll-view warning or a `RenderFlex`/unbounded-height crash. By the end of this page you will know which widget to reach for, which parameters are even available to you, and how to verify the choice from the test suite.

Sources: [widget.dart](lib/src/widget.dart#L445-L581), [zuraffa_markdown.dart](lib/zuraffa_markdown.dart#L8-L10)

## One Base Class, Two Concrete Widgets

Both widgets are thin subclasses of the abstract `MarkdownWidget`. That base class holds every shared parameter (`data`, `selectable`, `styleSheet`, `onTapLink`, `builders`, and so on) and, crucially, all the parsing work: it converts the string into an abstract syntax tree and hands the nodes to `MarkdownBuilder`. The only thing each subclass contributes is the `build` method that decides what to wrap the finished children in. In other words, **the content is identical; the container is the choice**.

```mermaid
classDiagram
    class MarkdownWidget {
        <<abstract>>
        +String data
        +bool selectable
        +MarkdownStyleSheet? styleSheet
        +MarkdownTapLinkCallback? onTapLink
        +bool fitContent
        +build(context, children)*
    }
    class Markdown {
        +EdgeInsets padding
        +ScrollController? controller
        +ScrollPhysics? physics
        +bool shrinkWrap
        +bool noScroll
    }
    class MarkdownBody {
        +bool shrinkWrap
    }
    MarkdownWidget <|-- Markdown
    MarkdownWidget <|-- MarkdownBody
```

Because the base constructor is `const` and both subclasses forward to it with `super.*`, every shared parameter keeps its default in both widgets — with two deliberate exceptions that the subclasses override: `styleSheetTheme` is reset to `null` and `fitContent` is set to `true` by `MarkdownBody`. Those two overrides are the source of most "why does it look different?" confusion.

Sources: [widget.dart](lib/src/widget.dart#L199-L343), [widget.dart](lib/src/widget.dart#L456-L480), [widget.dart](lib/src/widget.dart#L511-L538)

## Side-by-Side Comparison

| Aspect | `Markdown` | `MarkdownBody` |
| --- | --- | --- |
| Scrolling | Yes — wraps children in a `ListView` | No — wraps children in a `Column` |
| Default padding | `EdgeInsets.all(16.0)` | None (you position it yourself) |
| `shrinkWrap` default | `false` (the `ListView` flag) | `true` (the `Column` main-axis size) |
| `fitContent` default | `false` — children stretch to full width | `true` — children take minimum width |
| Extra parameters | `padding`, `controller`, `physics`, `noScroll` | none beyond the shared set |
| Best for | A page of Markdown that owns the screen | Markdown embedded in a layout you control |

The padding asymmetry is easy to miss: `Markdown` ships with a 16-pixel inset so a full-screen document does not touch the edges, while `MarkdownBody` deliberately adds nothing so it can be dropped into a `Card`, a `Row`, or a dialog without fighting your own spacing.

Sources: [widget.dart](lib/src/widget.dart#L488-L497), [widget.dart](lib/src/widget.dart#L532-L538), [widget.dart](lib/src/widget.dart#L564-L580)

## Use `Markdown` for a Standalone Document

Reach for `Markdown` when the rendered document is the primary content of a route: an article, a changelog, a help page. It gives you a scrollable `ListView`, a `ScrollController` for programmatic scrolling, `physics` for custom scroll behaviour, and the 16-pixel default padding. The widget tree it produces is predictable and asserted in the tests: `Markdown` → `ListView` → … → `SliverPadding` → `SliverList`, and the `controller` you pass in is the one actually driving the scroll position.

```dart
Markdown(
  controller: _controller,
  data: '# Release notes\n\n- item one\n- item two',
  onTapLink: (String text, String? href, String title) {
    // decide what a tap does — links are not followed automatically
  },
);
```

Sources: [widget.dart](lib/src/widget.dart#L509-L580), [scrollable_test.dart](test/scrollable_test.dart#L56-L76), [README.md](README.md#L163-L179)

## Use `MarkdownBody` When You Own the Layout

Reach for `MarkdownBody` when the Markdown is one element among many: a description inside a list tile, a preview inside a card, several rendered snippets stacked in a column. It renders a `Column` sized to its content (`shrinkWrap: true`) and, by default, does not stretch its children to the full available width (`fitContent: true`). The example app's emoji demo is exactly this shape — two `MarkdownBody` widgets stacked in a `Column` with a spacer between them, no scrolling of their own.

```dart
Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: <Widget>[
    MarkdownBody(data: '# Using Emoji Syntax\nSimple test :smiley:!'),
    const SizedBox(height: 24),
    MarkdownBody(data: '# Extended\nSimple test :thumbsup:!'),
  ],
);
```

Two behaviours are worth internalising. First, `shrinkWrap: true` means "take the minimum height that wraps the content"; set it to `false` and the widget expands to the maximum height the parent allows — the tests demonstrate both by placing the widget in a `Stack` and measuring its rectangle. Second, when the document happens to produce exactly **one** top-level child and `shrinkWrap` is `true`, the `Column` is skipped altogether and that single child is returned directly, which is a small but real difference in the resulting tree.

Sources: [widget.dart](lib/src/widget.dart#L482-L497), [markdown_body_shrink_wrap_test.dart](test/markdown_body_shrink_wrap_test.dart#L15-L68), [extended_emoji_demo.dart](example/lib/demos/extended_emoji_demo.dart#L84-L93), [markdown_body_shrink_wrap_demo.dart](example/lib/demos/markdown_body_shrink_wrap_demo.dart#L78-L90)

## Decision Flow

```mermaid
flowchart TD
    A["I need to render Markdown"] --> B{"Is the document already inside<br/>a scrollable parent?"}
    B -- "Yes" --> C["Markdown with noScroll: true"]
    B -- "No" --> D{"Should the Markdown fill the screen<br/>and scroll on its own?"}
    D -- "Yes" --> E["Markdown"]
    D -- "No" --> F{"Should it size to its content<br/>inside my own layout?"}
    F -- "Yes" --> G["MarkdownBody (defaults)"]
    F -- "No, it must fill the height" --> H["MarkdownBody with shrinkWrap: false"]
    C --> I["Padding is applied per child,<br/>so set padding: EdgeInsets.zero<br/>if your parent already insets"]
```

The `noScroll` branch is the answer to the most frequent real-world question — "I already have a `SingleChildScrollView` or a `CustomScrollView`, what now?" — and it exists precisely so you do not have to nest a `ListView` inside another scrollable. Note that in this branch `Markdown` ignores `controller`, `physics`, and its own `shrinkWrap` flag, and instead wraps each rendered child in a `Padding` before stacking them in a `Column`; that per-child padding is why the default 16-pixel inset still applies even though there is no `ListView`.

Sources: [widget.dart](lib/src/widget.dart#L559-L572), [scrollable_test.dart](test/scrollable_test.dart#L154-L181), [README.md](README.md#L194-L196)

## Parameters You Can Only Reach From One Widget

Beginners often try to pass a `Markdown` parameter to a `MarkdownBody` and are surprised when it does not compile. The split is clean:

| Parameter | `Markdown` | `MarkdownBody` | Notes |
| --- | --- | --- | --- |
| `padding` | ✅ `EdgeInsets.all(16.0)` | ❌ | `MarkdownBody` has no built-in inset |
| `controller` | ✅ | ❌ | Only meaningful with the `ListView` |
| `physics` | ✅ | ❌ | Only meaningful with the `ListView` |
| `noScroll` | ✅ default `false` | ❌ | Switches to a padded `Column` |
| `shrinkWrap` | ✅ default `false` | ✅ default `true` | Different meaning: `ListView` flag vs `Column` main-axis size |
| `fitContent` | ❌ (fixed `false`) | ✅ default `true` | Controls stretch vs minimum width |

The `fitContent` restriction is the subtle one. `Markdown` does not expose it, so its list rows and block columns always stretch (`CrossAxisAlignment.stretch`, `FlexFit.tight`); `MarkdownBody` with `fitContent: true` switches those to `CrossAxisAlignment.start`, `MainAxisSize.min`, and `FlexFit.loose`. If you need shrink-to-width behaviour with scrolling, the practical route is `MarkdownBody(fitContent: true)` inside your own `SingleChildScrollView`.

Sources: [widget.dart](lib/src/widget.dart#L203-L226), [widget.dart](lib/src/widget.dart#L456-L479), [widget.dart](lib/src/widget.dart#L511-L537), [builder.dart](lib/src/builder.dart#L392-L444), [list_test.dart](test/list_test.dart#L179-L200)

## A Note on `MarkdownRaw`

The README's feature list and comparison table name a third widget, `MarkdownRaw`, "for rendering without Material theming". **No such class exists in this version of the source** — the library exports `builder.dart`, `style_sheet.dart`, and `widget.dart`, and `widget.dart` defines only `MarkdownWidget`, `MarkdownBody`, and `Markdown`. Treat the README row as inherited documentation debt from the upstream project rather than an API you can call. If you want non-Material typography, the supported path is to pass your own `MarkdownStyleSheet` to either widget; theming is discussed further in [MarkdownStyleSheet Construction, Copying, and Merging](10-markdownstylesheet-construction-copying-and-merging).

Sources: [README.md](README.md#L46-L48), [README.md](README.md#L186-L192), [zuraffa_markdown.dart](lib/zuraffa_markdown.dart#L8-L10), [widget.dart](lib/src/widget.dart#L454-L509), [CHANGELOG.md](CHANGELOG.md#L22-L24)

## Behaviour That Is Identical in Both Widgets

Anything that is not about layout behaves the same way, so this part of the decision is low-stakes. Both widgets are **theme-aware by default**: they compute a fallback `MarkdownStyleSheet` from your tree and merge your `styleSheet` over it, so a bare widget already looks native. Both default to `selectable: false`, which is what keeps them compatible with an enclosing `SelectionArea` — the selection tests drag across a `Markdown` inside a `SelectionArea` and expect the text to be captured, with `selectable` left at its default. Both accept the same `onTapLink`, `onSelectionChanged`, `contextMenuBuilder`, `imageBuilder`, `builders`, and `paddingBuilders`, and both share the same re-parse triggers, so the choice of container never changes how content updates.

Sources: [widget.dart](lib/src/widget.dart#L369-L380), [widget.dart](lib/src/widget.dart#L203-L226), [_functions_io.dart](lib/src/_functions_io.dart#L69-L99), [selection_area_compatibility_test.dart](test/selection_area_compatibility_test.dart#L14-L41)

## Common Layout Mistakes

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| `Incorrect use of ParentDataWidget` / viewport overflow | `Markdown` (a `ListView`) inside another scrollable | `Markdown(noScroll: true, ...)`, or use `MarkdownBody` |
| Unbounded height / `RenderFlex` assertion | `MarkdownBody(shrinkWrap: false)` inside an `Expanded`, `Row`, or `ListView` | Keep `shrinkWrap: true`, or give the parent bounded height |
| Content hugs the screen edges | `MarkdownBody` has no default padding | Wrap it in your own `Padding` |
| Rendered blocks are narrower than expected | `MarkdownBody`'s `fitContent: true` default | Wrap in a `SizedBox`/parent that stretches, or use `Markdown` |
| Double scrollbars inside a card | `Markdown` used where embedding was intended | Switch to `MarkdownBody` |

Sources: [widget.dart](lib/src/widget.dart#L482-L497), [widget.dart](lib/src/widget.dart#L564-L580), [scrollable_test.dart](test/scrollable_test.dart#L154-L181)

## Where to Go Next

Now that the container question is settled, the natural progression is to see the widgets in action and then wire up interaction. Continue with [Exploring the Example Application and Demos](4-exploring-the-example-application-and-demos) to run the demos that exercise each choice — including the `shrinkWrap` toggle demo — then move on to [Handling Links, Images, and Text Selection](5-handling-links-images-and-text-selection) for the callbacks that both widgets share. If you came here straight from installation, [Quick Start](2-quick-start) covers the minimal constructor. For the mechanics behind the container, read [Widget Layer and State Lifecycle Management](6-widget-layer-and-state-lifecycle-management) and [Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics); for the styling defaults mentioned above, see [Theme Family Detection across material_ui and SDK Themes](9-theme-family-detection-across-material_ui-and-sdk-themes).