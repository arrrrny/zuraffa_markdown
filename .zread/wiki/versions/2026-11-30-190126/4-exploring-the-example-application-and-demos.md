The `example/` directory is a complete, runnable Flutter application whose only job is to teach the `zuraffa_markdown` API by demonstration. Rather than describing rendering behaviour in prose, it presents **nine self-contained demos**, each of which pairs a live rendered view with the raw Markdown source and an explanatory note. This page is an orientation guide: how the app is assembled, how to run it, what each demo teaches, and where the shared scaffolding lives. By the end you should be able to open the app, tap any card, and know exactly which file to read to understand what you are seeing.

Sources: [pubspec.yaml](example/pubspec.yaml#L1-L3), [README.md](example/README.md#L1-L4)

## Running the Example Application

The example is a standalone Flutter app (`project_type: app`) that depends on the library through a relative path, so any change you make in `lib/` of the package is immediately visible when you hot-reload the example. It declares `markdown`, `material_ui`, and `zuraffa_markdown` as dependencies, and registers a single asset directory plus one bundled font, **Roboto Mono**, which the Raw tab uses to render source text in a monospaced face. Because the asset directory is declared as a whole (`assets/`), every file under it is available through `rootBundle` without further registration.

Sources: [pubspec.yaml](example/pubspec.yaml#L9-L34), [.metadata](example/.metadata#L1-L10)

There are three distinct entry points into the app, and knowing which one you launched explains what you see on screen. The default target is `lib/main.dart`, which boots the full demo gallery. The second, `lib/material_ui_demo.dart`, is a single-screen proof that Markdown renders inside a `material_ui` tree with no SDK `Theme` ancestor, and must be selected explicitly with `flutter run -t lib/material_ui_demo.dart`. The third, `lib/readme_excerpts.dart`, is not an app at all but a **code-excerpt fixture** whose `// #docregion` markers are spliced into the root `README.md`.

| Entry point | Type | Purpose | How to launch |
| --- | --- | --- | --- |
| `lib/main.dart` | Flutter app | Demo gallery with nine cards | `flutter run` (default) |
| `lib/material_ui_demo.dart` | Flutter app | Renders Markdown under `material_ui` theming | `flutter run -t lib/material_ui_demo.dart` |
| `lib/readme_excerpts.dart` | Dart library | Supplies `README.md` code excerpts | Not runnable; referenced by `README.md` |

Sources: [main.dart](example/lib/main.dart#L59-L76), [material_ui_demo.dart](example/lib/material_ui_demo.dart#L1-L17), [readme_excerpts.dart](example/lib/readme_excerpts.dart#L13-L20)

## Project Structure

The example's `lib/` tree separates cleanly into four concerns: `screens/` holds navigation and presentation, `demos/` holds one file per teaching example, `shared/` holds the contract and reusable controls, and two loose top-level files hold the alternate entry point and the README fixtures. This layout means that reading a single demo file is almost always sufficient — a demo imports only the shared contract and, when it needs a control, the shared dropdown.

```
example/
├── lib/
│   ├── main.dart                     # App entry: MaterialApp + onGenerateRoute
│   ├── material_ui_demo.dart         # Alternate entry: material_ui theming proof
│   ├── readme_excerpts.dart          # README code-excerpt fixtures
│   ├── demos/                        # Nine teaching demos (one file each)
│   │   ├── minimal_markdown_demo.dart
│   │   ├── basic_markdown_demo.dart
│   │   ├── wrap_alignment_demo.dart
│   │   ├── subscript_syntax_demo.dart
│   │   ├── extended_emoji_demo.dart
│   │   ├── original_demo.dart
│   │   ├── centered_header_demo.dart
│   │   ├── markdown_body_shrink_wrap_demo.dart
│   │   └── custom_bullet_list_demo.dart
│   ├── screens/
│   │   ├── home_screen.dart          # Scrollable list of DemoCards
│   │   ├── demo_card.dart            # Tappable card (title + description)
│   │   └── demo_screen.dart          # Three-tab detail view
│   └── shared/
│       ├── markdown_demo_widget.dart # Abstract contract every demo implements
│       ├── dropdown_menu.dart        # Generic labelled dropdown control
│       └── markdown_extensions.dart  # Enum ↔ markdown package mappings
├── assets/                           # markdown_test_page.md, logo.png, legacy data
├── fonts/                            # RobotoMono-Regular.ttf
└── integration_test/                 # On-device tests + widget harness
```

Sources: [main.dart](example/lib/main.dart#L59-L63), [home_screen.dart](example/lib/screens/home_screen.dart#L1-L17), [markdown_demo_widget.dart](example/lib/shared/markdown_demo_widget.dart#L1-L8)

## Application Architecture

The app uses a deliberately minimal two-level navigation scheme: a `HomeScreen` that lists cards, and a `DemoScreen` that renders one demo across three tabs. Navigation state is passed as a **single argument object** — the `MarkdownDemoWidget` instance itself — through `onGenerateRoute`, which means the detail screen needs no lookup table or index bookkeeping. Every demo therefore carries its own title, description, data, and notes with it.

```mermaid
flowchart TD
    A["main()<br/>runApp(MaterialApp)"] --> B["HomeScreen<br/>ListView of DemoCards"]
    B --> C["DemoCard<br/>title + description"]
    C -->|"onTap"| D["Navigator.pushNamed<br/>arguments: MarkdownDemoWidget"]
    D --> E["onGenerateRoute"]
    E --> F["DemoScreen<br/>DefaultTabController(length: 3)"]
    F --> G["Formatted tab<br/>the demo widget itself"]
    F --> H["Raw tab<br/>Future&lt;String&gt; data"]
    F --> I["Notes tab<br/>Future&lt;String&gt; notes"]
```

Sources: [main.dart](example/lib/main.dart#L65-L76), [demo_card.dart](example/lib/screens/demo_card.dart#L17-L21), [demo_screen.dart](example/lib/screens/demo_screen.dart#L22-L45)

`HomeScreen` is a `StatelessWidget` that constructs a fixed, ordered list of nine `MarkdownDemoWidget` instances and maps each one to a `DemoCard` inside a `ListView`. The ordering is pedagogical rather than alphabetical: it begins with the minimal case and progresses toward the more elaborate customisation demos. Because the list is a compile-time constant, adding a new demo is a two-line change — create the file, then add an entry to `_demos`.

Sources: [home_screen.dart](example/lib/screens/home_screen.dart#L21-L50)

`DemoCard` is the whole of the interaction surface on the home screen: a `GestureDetector` wrapping a fixed-width blue `Card` that shows the demo's `title` and `description`. Note the constructor parameter is literally named `widget`, which shadows Flutter's `Widget.widget` getter inside the class body — legal, but worth recognising when you read the file for the first time.

Sources: [demo_card.dart](example/lib/screens/demo_card.dart#L12-L44)

## The Demo Contract: MarkdownDemoWidget

Every demo implements one abstract contract, and that contract is what makes the gallery uniform. `MarkdownDemoWidget` extends `Widget` but declares no `build` method; instead it adds four getters. Concrete demos extend `StatelessWidget` or `StatefulWidget` and `implements MarkdownDemoWidget`, satisfying the interface while keeping their own lifecycle. The two `Future<String>` members are the key design decision: they let a demo source its Markdown from a bundled asset asynchronously, and they let the detail screen show a spinner while loading.

| Member | Type | Consumed by | Contract intent |
| --- | --- | --- | --- |
| `title` | `String` | Card, AppBar | Short unique identifier for the demo |
| `description` | `String` | Card | Terse explanation, no more than three sentences |
| `data` | `Future<String>` | Formatted tab, Raw tab | The Markdown source under demonstration |
| `notes` | `Future<String>` | Notes tab | Rich Markdown explanation of the syntax |

Sources: [markdown_demo_widget.dart](example/lib/shared/markdown_demo_widget.dart#L9-L35)

The contract's own doc comments are the authoritative specification for what each member should contain, which is why they are worth reading before writing a tenth demo. `data` may be arbitrarily long or short, and the same string feeds both the rendered view and the raw source view, guaranteeing the two tabs can never drift apart.

Sources: [markdown_demo_widget.dart](example/lib/shared/markdown_demo_widget.dart#L12-L34)

## The Three-Tab Demo Screen

`DemoScreen` wraps its content in a `DefaultTabController` of length three and labels the tabs **Formatted**, **Raw**, and **Notes**. The first tab renders the demo widget itself, the second renders the future `data` string verbatim, and the third renders the future `notes` string *as Markdown*. This arrangement turns every demo into a self-documenting unit: you see the output, the input, and the explanation side by side.

| Tab | Widget | Source | Rendering |
| --- | --- | --- | --- |
| Formatted | `DemoFormattedView` | the demo's `build` | Live `Markdown` output, centred, max width 1250 |
| Raw | `DemoRawDataView` | `child.data` | Plain `Text` in Roboto Mono on a scrolling canvas |
| Notes | `DemoNotesView` | `child.notes` | `Markdown` with the GitHub Flavored extension set |

Sources: [demo_screen.dart](example/lib/screens/demo_screen.dart#L20-L45), [demo_screen.dart](example/lib/screens/demo_screen.dart#L47-L89), [demo_screen.dart](example/lib/screens/demo_screen.dart#L124-L141)

The Formatted tab constrains the demo to a maximum width of 1250 logical pixels and centres it, which keeps line lengths readable on wide desktop and web windows. The Raw tab deliberately switches to the bundled **Roboto Mono** font and black text so that Markdown syntax characters are unambiguous. The Notes tab is itself a `Markdown` widget configured with `MarkdownExtensionSet.githubFlavored.value` and an `onTapLink` handler that opens an `AlertDialog` describing the link text, destination, and title — a safe, offline stand-in for a real `url_launcher` call.

Sources: [demo_screen.dart](example/lib/screens/demo_screen.dart#L54-L57), [demo_screen.dart](example/lib/screens/demo_screen.dart#L74-L80), [demo_screen.dart](example/lib/screens/demo_screen.dart#L96-L134)

## Catalogue of the Nine Demos

Each demo isolates one capability. The table below is the fastest route from a question to a file: find the behaviour you care about, open that demo, and read both its `build` method and its `_notes` constant, which contains the same explanation the app displays.

| Demo class | File | Teaches | Statefulness |
| --- | --- | --- | --- |
| `MinimalMarkdownDemo` | `minimal_markdown_demo.dart` | The smallest possible `Markdown(data:)` usage | Stateless |
| `BasicMarkdownDemo` | `basic_markdown_demo.dart` | Effect of the four extension sets, switchable live | Stateful |
| `WrapAlignmentDemo` | `wrap_alignment_demo.dart` | `textAlign`/`*Align` plus `blockSpacing` and a custom padding builder | Stateful |
| `SubscriptSyntaxDemo` | `subscript_syntax_demo.dart` | Custom inline syntax + `MarkdownElementBuilder` | Stateless |
| `ExtendedEmojiDemo` | `extended_emoji_demo.dart` | Subclassing an existing inline syntax to intercept `onMatch` | Stateless |
| `OriginalMarkdownDemo` | `original_demo.dart` | The pre-0.4.4 demo, kept for reference; `selectable` + scroll controller | Stateless |
| `CenteredHeaderDemo` | `centered_header_demo.dart` | Overriding `h2`/`h6` builders to centre text | Stateless |
| `MarkdownBodyShrinkWrapDemo` | `markdown_body_shrink_wrap_demo.dart` | `MarkdownBody.shrinkWrap` true vs false | Stateful |
| `CustomBulletListDemo` | `custom_bullet_list_demo.dart` | `bulletBuilder` with `BulletStyle` and nesting level | Stateless |

Sources: [home_screen.dart](example/lib/screens/home_screen.dart#L26-L36), [minimal_markdown_demo.dart](example/lib/demos/minimal_markdown_demo.dart#L95-L118), [basic_markdown_demo.dart](example/lib/demos/basic_markdown_demo.dart#L50-L71), [wrap_alignment_demo.dart](example/lib/demos/wrap_alignment_demo.dart#L35-L56), [subscript_syntax_demo.dart](example/lib/demos/subscript_syntax_demo.dart#L95-L131), [extended_emoji_demo.dart](example/lib/demos/extended_emoji_demo.dart#L52-L101), [original_demo.dart](example/lib/demos/original_demo.dart#L148-L186), [centered_header_demo.dart](example/lib/demos/centered_header_demo.dart#L31-L74), [markdown_body_shrink_wrap_demo.dart](example/lib/demos/markdown_body_shrink_wrap_demo.dart#L34-L97), [custom_bullet_list_demo.dart](example/lib/demos/custom_bullet_list_demo.dart#L49-L83)

Two demos load their Markdown from the bundled asset `assets/markdown_test_page.md` through `rootBundle`, which is why their `data` getter returns a `Future` that resolves asynchronously; the rest return `Future.value` of a compile-time constant. The asset is a 199-line document that exercises headings, paragraphs, emphasis, and the remaining constructs, making it a stable fixture for the extension-set and alignment demos alike.

Sources: [basic_markdown_demo.dart](example/lib/demos/basic_markdown_demo.dart#L63-L64), [wrap_alignment_demo.dart](example/lib/demos/wrap_alignment_demo.dart#L48-L49)

### Following a Demo From Tap to Render

The path from a card tap to pixels on screen is short enough to hold in your head, and tracing it once makes the rest of the codebase predictable. The `arguments` object is the demo instance, so the detail screen never needs to know which demo it is showing.

```mermaid
sequenceDiagram
    participant U as User
    participant C as DemoCard
    participant N as Navigator
    participant R as onGenerateRoute
    participant D as DemoScreen
    participant V as DemoFormattedView
    U->>C: tap
    C->>N: pushNamed('/demoScreen', arguments: demo)
    N->>R: settings.arguments
    R->>D: MaterialPageRoute(child: DemoScreen)
    D->>V: TabBarView index 0
    V->>V: demo.build(context) → Markdown
```

Sources: [demo_card.dart](example/lib/screens/demo_card.dart#L17-L21), [main.dart](example/lib/main.dart#L70-L73), [demo_screen.dart](example/lib/screens/demo_screen.dart#L35-L41)

## Shared Building Blocks

Two shared helpers account for most of the repetition across demos. `DropdownMenu<T>` is a generic, labelled dropdown that takes a `Map<String, T>` of display labels to values, an initial value, and an `onChanged` callback; it applies sensible defaults for background, padding, and margin so a demo only supplies the items and label. Every interactive demo composes one or more of these above an `Expanded` Markdown view.

Sources: [dropdown_menu.dart](example/lib/shared/dropdown_menu.dart#L9-L44), [wrap_alignment_demo.dart](example/lib/demos/wrap_alignment_demo.dart#L80-L105)

`markdown_extensions.dart` provides two enums-with-extensions that bridge the example's UI vocabulary and the `markdown` package's types. `MarkdownExtensionSet` maps `none`, `commonMark`, `githubFlavored`, and `githubWeb` to both a human-readable `displayTitle` and the corresponding `md.ExtensionSet` value, while `WrapAlignmentExtension` supplies display titles for all six `WrapAlignment` cases. These mappings are what let the dropdowns be built generically from `Enum.values`.

Sources: [markdown_extensions.dart](example/lib/shared/markdown_extensions.dart#L10-L57), [basic_markdown_demo.dart](example/lib/demos/basic_markdown_demo.dart#L76-L79)

## The material_ui Entry Point

The second runnable target exists to prove the fork's central claim: Markdown renders correctly inside an application built entirely on `material_ui`, where no SDK `Theme` ancestor exists anywhere in the tree. The file imports only `package:material_ui/material_ui.dart` and `package:zuraffa_markdown/zuraffa_markdown.dart` — there is no `package:flutter/material.dart` import — and renders a document that touches every supported construct: emphasis, blockquote, ordered and unordered lists, task lists, a table, a horizontal rule, a fenced code block, and a link. This is the shortest possible verification that theme-family resolution works outside the SDK theme.

Sources: [material_ui_demo.dart](example/lib/material_ui_demo.dart#L19-L78)

## Assets, Fonts, and Build Flags

Three assets ship with the example. `markdown_test_page.md` is the active fixture used by two demos; `original_markdown_example_data.md` is a 112-line legacy fixture retained alongside the preserved original demo; and `logo.png` supports image rendering. The `Roboto Mono` font is declared under the family name that `DemoRawDataView` requests, so the Raw tab renders correctly without any fallback. A separate `.pluginToolsConfig.yaml` injects `--no-tree-shake-icons` and `--dart-define=buildmode=testing` into plugin tooling builds so that golden and icon-dependent tests see a stable icon set.

Sources: [pubspec.yaml](example/pubspec.yaml#L25-L34), [demo_screen.dart](example/lib/screens/demo_screen.dart#L78-L79), [.pluginToolsConfig.yaml](example/.pluginToolsConfig.yaml#L1-L5)

## On-Device Integration Tests

The example doubles as the host for the package's integration test suite, which runs against a real device or emulator. `markdown_harness.dart` supplies two tiny wrappers — `buildMarkdownApp` for the scrolling `Markdown` widget and `buildMarkdownBodyApp` for the non-scrolling `MarkdownBody` — so tests can pump a deterministic tree without navigating the demo gallery. `app_render_test.dart` then asserts five behaviours: link taps fire `onTapLink` with the correct href, a long document only builds its sentinel after a drag, GFM task lists render checkbox icons, selectable text surfaces the Copy toolbar on long press, and finally that the real app launches and shows the `Markdown Demos` app bar.

Sources: [markdown_harness.dart](example/integration_test/markdown_harness.dart#L8-L31), [app_render_test.dart](example/integration_test/app_render_test.dart#L13-L81)

Execution is wrapped by `scripts/integration_test.sh`, which changes into `example/`, runs `flutter pub get`, and then runs `flutter test integration_test`, optionally targeting a specific device via the `ANDROID_DEVICE` environment variable. Locally you pass a device id such as `emulator-5554`; in CI the variable is omitted so the single booted emulator is auto-selected.

Sources: [integration_test.sh](scripts/integration_test.sh#L1-L19)

## Where to Go Next

Having read this page you can navigate the example app and locate the file behind any behaviour it demonstrates. The natural progression from here is to learn the two rendering entry points in depth, then to see how the interactive features you just observed are wired, and only then to move into the package internals.

1. [Choosing the Right Rendering Widget](3-choosing-the-right-rendering-widget) — understand why `MarkdownBodyShrinkWrapDemo` and `OriginalMarkdownDemo` use different widgets, and which one your app needs.
2. [Handling Links, Images, and Text Selection](5-handling-links-images-and-text-selection) — turn the `onTapLink` dialogs you saw in the Notes tab and `BasicMarkdownDemo` into real URL handling, and enable selection as `OriginalMarkdownDemo` does.
3. [Widget Layer and State Lifecycle Management](6-widget-layer-and-state-lifecycle-management) — see what happens inside the `Markdown` widget that every demo instantiates.
4. [Custom Markdown Syntaxes and Extension Sets](11-custom-markdown-syntaxes-and-extension-sets) — go deeper on `SubscriptSyntaxDemo`, `ExtendedEmojiDemo`, and the four extension sets behind `BasicMarkdownDemo`.
5. [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders) — expand on the builders used by `CenteredHeaderDemo`, `WrapAlignmentDemo`'s `CustomPaddingBuilder`, and `CustomBulletListDemo`.
6. [Unit, Golden, and On-Device Integration Test Suites](13-unit-golden-and-on-device-integration-test-suites) — see how the example's integration tests fit into the wider testing strategy.