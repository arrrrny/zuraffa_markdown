This page takes you from zero to a rendered Markdown document in a Flutter app. By the end you will have added the dependency, imported the library, rendered your first Markdown string, chosen the correct rendering widget for your layout, applied basic styling, and wired up link taps. Every snippet is drawn from the package's own source and example code, so you can copy it directly. The scope here is strictly the minimal happy path — deeper rendering mechanics, theme resolution, and custom builders live in later pages.

Sources: [pubspec.yaml](pubspec.yaml#L1-L13), [zuraffa_markdown.dart](lib/zuraffa_markdown.dart#L5-L10)

## Step 1 — Install and Import

`zuraffa_markdown` is a Markdown renderer for Flutter with first-class `material_ui` support. It is a Zuraffa-maintained continuation of `flutter_markdown_plus`, itself the continuation of the original `flutter_markdown`. The public API is unchanged from its predecessor, so if you are migrating you only swap the dependency name and the import line. Add the package with the standard Flutter command, then import the single barrel library file wherever you render Markdown.

```bash
flutter pub add zuraffa_markdown
```

```dart
import 'package:zuraffa_markdown/zuraffa_markdown.dart';
```

The barrel file re-exports three source libraries — `builder.dart`, `style_sheet.dart`, and `widget.dart` — so a single import exposes every public widget, style class, and builder interface you need. The package requires Dart SDK `^3.13.0` and Flutter `>=3.47.0`, and depends on `markdown`, `meta`, `path`, `material_ui`, and `cupertino_ui`.

Sources: [README.md](README.md#L57-L90), [zuraffa_markdown.dart](lib/zuraffa_markdown.dart#L8-L10), [pubspec.yaml](pubspec.yaml#L11-L22)

## Step 2 — Render Your First Markdown

The core idea is simple: pass a Markdown-formatted string to a widget's `data` parameter and it renders a rich text representation. The minimal, complete app below creates a scrollable Markdown view inside a `Scaffold` body — headers, rules, and emphasis all come from plain text syntax. This is the canonical "hello world" the package ships in its own example header.

```dart
import 'package:flutter/material.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

const String _markdownData = """
# Minimal Markdown Test
---
This is a simple Markdown test. Provide a text string with Markdown tags
to the Markdown widget and it will display the formatted output in a
scrollable widget.

## Section 1
Maecenas eget **arcu egestas**, mollis ex vitae, posuere magna.
""";

void main() {
  runApp(
    MaterialApp(
      title: 'Markdown Demo',
      home: Scaffold(
        appBar: AppBar(title: const Text('Simple Markdown Demo')),
        body: SafeArea(child: Markdown(data: _markdownData)),
      ),
    ),
  );
}
```

Under the hood the widget parses the string into an abstract syntax tree using the Dart `markdown` package (defaulting to the **GitHub Flavored** extension set), then walks that tree to build Flutter widgets. Inline HTML is not supported — Flutter is not a browser — so raw HTML tags in your source are ignored rather than rendered.

Sources: [main.dart](example/lib/main.dart#L4-L51), [README.md](README.md#L163-L184), [widget.dart](lib/src/widget.dart#L369-L384)

## Step 3 — Choose the Right Widget

The package exposes three widgets that share the same parsing engine but differ in how they lay out and theme their content. Choosing correctly is the single most important decision for a beginner, because the wrong choice produces either nested scroll views or missing Material styling. `Markdown` and `MarkdownBody` differ only in scrolling and default sizing; `MarkdownRaw` drops Material theming entirely.

| Widget | Scrolls? | Default sizing | Use it when |
| --- | --- | --- | --- |
| `Markdown` | Yes (`ListView`) | Fills available height | You want a standalone, scrollable view of the content. |
| `MarkdownBody` | No (`Column`) | `shrinkWrap: true`, `fitContent: true` | You want to embed Markdown inside your own layout; it sizes to its content. |
| `MarkdownRaw` | No | Unstyled | You want rendering without Material theming. |

```dart
const Markdown(data: markdownSource);      // scrolling
const MarkdownBody(data: markdownSource);  // non-scrolling, shrink-wrapped
```

If you need to render inside an existing scroll view — for example a `CustomScrollView` or a `Column` within a `SingleChildScrollView` — use `Markdown` with `noScroll: true`. That makes it lay out as a plain non-scrolling `Column` of padded children instead of managing its own `ListView`, avoiding the "scroll inside a scroll" conflict.

Sources: [README.md](README.md#L186-L196), [widget.dart](lib/src/widget.dart#L445-L497), [widget.dart](lib/src/widget.dart#L500-L580)

## Step 4 — Style the Output

By default the widgets infer their styles from the current theme, so a bare `Markdown` widget already looks native. When you want to override specific elements, build a `MarkdownStyleSheet` and pass it via `styleSheet`. The idiomatic approach is to start from `MarkdownStyleSheet.fromTheme(...)` and override only the fields you care about using `copyWith`, so everything else stays theme-consistent.

```dart
MarkdownBody(
  data: markdownSource,
  styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
    h1: Theme.of(context).textTheme.headlineMedium,
    code: const TextStyle(
      fontFamily: 'monospace',
      backgroundColor: Color(0x11000000),
    ),
    blockquotePadding: const EdgeInsets.all(12),
  ),
);
```

The style sheet maps `TextStyle` objects (and paddings, decorations, alignments) to element tags such as `h1`–`h6`, `p`, `code`, `blockquote`, `tableHead`, and `tableBody`. When no `styleSheet` is supplied, the widget computes a fallback from the theme family it detects in the tree, then merges your partial sheet over it — so you never have to specify every field.

Sources: [README.md](README.md#L215-L232), [style_sheet.dart](lib/src/style_sheet.dart#L15-L106), [widget.dart](lib/src/widget.dart#L369-L371)

## Step 5 — Handle Link Taps

Markdown links are **not** followed automatically — you decide what a tap does. Provide an `onTapLink` callback that receives the link text, the destination `href`, and the title, then open the URL yourself (commonly with the `url_launcher` package). This deliberate design keeps the rendering layer free of navigation side effects.

```dart
Markdown(
  data: '[Flutter](https://flutter.dev)',
  onTapLink: (String text, String? href, String title) {
    if (href != null) {
      launchUrl(Uri.parse(href));
    }
  },
);
```

The callback signature is `void Function(String text, String? href, String title)`, defined as `MarkdownTapLinkCallback`. Because `href` is nullable, guard against null before parsing it into a `Uri`.

Sources: [README.md](README.md#L198-L213), [widget.dart](lib/src/widget.dart#L30-L35)

## Configuration Quick Reference

The `MarkdownWidget` base constructor (shared by `Markdown`, `MarkdownBody`, and `MarkdownRaw`) accepts a small set of parameters that cover the majority of beginner needs. The table below summarizes the ones you are most likely to touch first; the rest are covered in the deep-dive pages.

| Parameter | Type / Default | Purpose |
| --- | --- | --- |
| `data` | `String` (required) | The Markdown source to render. |
| `selectable` | `bool`, default `false` | Enables text selection. |
| `styleSheet` | `MarkdownStyleSheet?` | Custom styles; inferred from theme when null. |
| `onTapLink` | `MarkdownTapLinkCallback?` | Handles link taps. |
| `onSelectionChanged` | callback? | Fires when selection changes (with `selectable`). |
| `onTapText` | `VoidCallback?` | Tap handler when `selectable` is true. |
| `imageDirectory` | `String?` | Base directory for local/network images. |
| `extensionSet` | `md.ExtensionSet?`, default GitHub Flavored | Markdown dialect. |
| `builders` / `paddingBuilders` | maps, default empty | Custom element and padding rendering. |
| `noScroll` | `bool`, default `false` (`Markdown` only) | Render as a non-scrolling `Column`. |

Sources: [widget.dart](lib/src/widget.dart#L203-L226), [widget.dart](lib/src/widget.dart#L509-L538)

## How the Pieces Fit Together

The diagram below shows the minimal data flow you have just used: your source string enters a concrete widget, is parsed into an AST, and is transformed into a Flutter widget tree that the framework paints. The three concrete widgets all inherit from the same abstract base, which is why they share parsing behavior and differ only in their final `build` layout.

```mermaid
flowchart TD
    A["Markdown source String"] --> B{"Concrete widget"}
    B --> C["Markdown (scrollable)"]
    B --> D["MarkdownBody (shrink-wrapped)"]
    B --> E["MarkdownRaw (unstyled)"]
    C --> F["MarkdownWidget base\nparse + build"]
    D --> F
    E --> F
    F --> G["markdown package\nparse to AST"]
    G --> H["MarkdownBuilder\nAST to widgets"]
    H --> I["Rendered Flutter widget tree"]
```

Sources: [zuraffa_markdown.dart](lib/zuraffa_markdown.dart#L8-L10), [widget.dart](lib/src/widget.dart#L199-L343), [widget.dart](lib/src/widget.dart#L369-L399)

## Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| "Scroll inside a scroll" error | `Markdown` placed inside another scroll view | Use `Markdown(noScroll: true)`. |
| Content is not selectable | `selectable` defaults to `false` | Set `selectable: true`, or wrap in a `SelectionArea`. |
| HTML tags appear as nothing | Inline HTML is unsupported by design | Use Markdown syntax or a custom `MarkdownElementBuilder`. |
| Links do nothing on tap | No `onTapLink` provided | Supply an `onTapLink` callback and launch the URL yourself. |
| Styling looks off under `material_ui` | Theme family resolution differs | See the theme-family deep dive; the fallback adapts automatically. |
| `:smiley:` shortcode not rendered | Emoji syntax is not in the default set | Add `md.EmojiSyntax()` via a custom `extensionSet`. |

Sources: [README.md](README.md#L131-L143), [README.md](README.md#L242-L302), [widget.dart](lib/src/widget.dart#L559-L562)

## Where to Go Next

You now have a working Markdown renderer. To refine your setup and go deeper, follow this reading progression within **Get Started**:

- [Choosing the Right Rendering Widget](3-choosing-the-right-rendering-widget) — a closer look at `Markdown`, `MarkdownBody`, and `MarkdownRaw` trade-offs.
- [Exploring the Example Application and Demos](4-exploring-the-example-application-and-demos) — run the bundled demo app to see every feature live.
- [Handling Links, Images, and Text Selection](5-handling-links-images-and-text-selection) — complete the interaction layer beyond basic link taps.

When you are ready for the internals, continue into **Deep Dive** with [Widget Layer and State Lifecycle Management](6-widget-layer-and-state-lifecycle-management) and [MarkdownStyleSheet Construction, Copying, and Merging](10-markdownstylesheet-construction-copying-and-merging).