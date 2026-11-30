The `zuraffa_markdown` package defends a complex rendering pipeline — Markdown parsing, AST traversal, dual-theme resolution, and native widget layout — with a **three-tier testing strategy**. Each tier answers a different question: *unit tests* verify that individual widgets and spans are constructed correctly, *golden tests* lock down pixel-exact visual output, and *on-device integration tests* confirm the widgets behave correctly on real engines. This page explains how those tiers are organized, the shared harness that underpins them, and the scripts that execute them locally, so you can extend the suite with confidence.

Sources: [render_golden_test.dart](test/render_golden_test.dart#L5-L23), [app_render_test.dart](example/integration_test/app_render_test.dart#L13-L16)

## The Three-Tier Test Architecture

The suite is deliberately layered so that each tier catches a distinct class of regression at the lowest possible cost. Unit tests run in milliseconds on the headless test engine and pinpoint *which* widget or span is wrong. Golden tests render representative documents and compare them against committed reference images to catch *visual* drift. Integration tests run on a real device or emulator to catch *platform and engine* behaviors that the headless tester cannot reproduce, such as text selection toolbars and lazy list building.

```mermaid
flowchart TD
    A["flutter test (validate.sh)"] --> B["Unit Suite<br/>test/*_test.dart"]
    A --> C["Golden Suite<br/>render_golden_test.dart + image goldens"]
    D["scripts/integration_test.sh"] --> E["On-Device Suite<br/>example/integration_test"]
    B --> F["Shared Harness<br/>utils.dart · flutter_test_config.dart · mocks"]
    C --> F
    E --> G["markdown_harness.dart"]
    style B fill:#e3f2fd
    style C fill:#fff3e0
    style E fill:#e8f5e9
```

The tiers are not independent — they share a common foundation of test configuration, helper utilities, and mock infrastructure, which keeps the individual test files small and focused on assertions rather than setup boilerplate.

Sources: [all.dart](test/all.dart#L5-L57), [integration_test.sh](scripts/integration_test.sh#L4-L19)

## Shared Harness and Test Configuration

Two files configure the environment for the entire unit and golden suite. The `testExecutable` hook in `flutter_test_config.dart` enables **leak tracking** across every test run, turning the suite into a guard against widget and object leaks; it also suppresses the unsupported-platform warning so the tests run cleanly on all hosts. This single hook means individual test files never need to opt into leak detection — it is global by default.

Sources: [flutter_test_config.dart](test/flutter_test_config.dart#L9-L13)

The `utils.dart` companion provides the reusable vocabulary that unit tests are written against. Its most important export is `boilerplate`, which wraps any child in a left-to-right `Directionality` so tests never depend on ambient directionality. Beyond that, it offers a family of assertion helpers — `expectWidgetTypes`, `expectTextStrings`, `expectTextSpanStyle`, `expectValidLink`, `expectInvalidLink`, and `expectTableSize` — that let tests assert on rendered structure without repeating extraction logic. It also defines a value type `MarkdownLink` for capturing tap results and a `TestAssetBundle` that serves a real `logo.png` from disk so asset-image tests work regardless of the working directory the runner uses.

Sources: [utils.dart](test/utils.dart#L19-L26), [utils.dart](test/utils.dart#L114-L133), [utils.dart](test/utils.dart#L199-L236)

Image tests need network responses without real sockets, so `image_test_mocks.dart` supplies a Mockito-based `TestHttpOverrides` that returns a **1×1 transparent PNG** for any URL. This lets image-rendering tests run hermetically and deterministically, with the mock installed once via `HttpOverrides.global` because the underlying client is a cached singleton.

Sources: [image_test_mocks.dart](test/image_test_mocks.dart#L10-L76), [image_test.dart](test/image_test.dart#L18-L24)

## The Unit Test Suite

The unit suite lives in `test/` as one file per Markdown feature, and every file follows the same contract: a `main()` that delegates to a top-level `defineTests()` function. This uniform shape is what allows `all.dart` to import each file under a namespace alias and invoke every `defineTests()` from a single entry point, so the entire suite can be run as one Dart program in addition to being discovered file-by-file by `flutter test`.

Sources: [all.dart](test/all.dart#L5-L57), [link_test.dart](test/link_test.dart#L13-L16)

The table below maps the unit files to the rendering concern each one pins down, illustrating how thoroughly the feature surface is covered.

| Test File | Concern Under Test |
| :--- | :--- |
| `link_test.dart`, `uri_test.dart` | Link spans, tap recognizers, unique-key assignment, URI handling |
| `image_test.dart` | Network/asset/file image resolution, sizing, custom builders |
| `list_test.dart`, `blockquote_test.dart`, `table_test.dart` | Block-level layout for lists, quotes, and GFM tables |
| `emphasis_test.dart`, `header_test.dart`, `line_break_test.dart`, `horizontal_rule_test.dart` | Inline and leaf-block styling |
| `custom_syntax_test.dart` | Extension syntaxes and custom element builders |
| `style_sheet_test.dart`, `theme_family_test.dart` | Style resolution across material_ui and SDK themes |
| `text_scaler_test.dart`, `text_alignment_test.dart`, `padding_test.dart` | Text scaling, alignment, and spacing |
| `scrollable_test.dart`, `markdown_body_shrink_wrap_test.dart` | Scroll-controller isolation and shrink-wrap behavior |
| `selection_area_compatibility_test.dart`, `context_menu_builder_test.dart`, `inline_widget_test.dart` | Selection, context menus, and inline widget integration |

Sources: [all.dart](test/all.dart#L5-L29), [scrollable_test.dart](test/scrollable_test.dart#L14-L56)

A representative unit test demonstrates the dominant pattern: pump a widget through `boilerplate`, then walk the rendered `TextSpan` tree to assert that each nested run carries a `TapGestureRecognizer` and that tapping propagates the correct link data. The tests frequently cite the GFM specification by example number, anchoring assertions to an external standard rather than to implementation trivia.

Sources: [link_test.dart](test/link_test.dart#L17-L53), [link_test.dart](test/link_test.dart#L147-L165)

## The Golden Test Suite

Golden tests protect the *visual* contract. The primary file, `render_golden_test.dart`, renders three representative documents — formatting/emphasis/blockquotes/lists, tables/task-lists, and inline/fenced code — and compares each against a committed PNG via `matchesGoldenFile`. To make the comparison meaningful, it loads the **real Roboto and MaterialIcons fonts** from the Flutter SDK (located through `FLUTTER_ROOT`) instead of the Ahem test font, so the goldens capture actual glyph shapes.

Sources: [render_golden_test.dart](test/render_golden_test.dart#L54-L106), [render_golden_test.dart](test/render_golden_test.dart#L108-L149)

Because pixel-exact comparison is sensitive to font rasterization, which varies across machines and Flutter versions, the suite is **conditionally skipped**. The `skip` flag is computed from four conditions — web, Linux, CI, or missing fonts — and the goldens only run in a local, non-CI, macOS/Windows environment where the fonts resolve. The header documents the regeneration workflow (`--update-goldens`) and the rationale for skipping in CI, since CI tracks an unpinned `stable` channel.

Sources: [render_golden_test.dart](test/render_golden_test.dart#L14-L44), [render_golden_test.dart](test/render_golden_test.dart#L153-L188)

A second, narrower golden set lives inside `image_test.dart`, comparing rendered asset images (both the resource-loaded logo and a custom-builder logo) against reference PNGs under `test/assets/images/golden/image_test/`. These are likewise skipped on web and Linux because goldens are platform-specific, and they force rasterization with `precacheImage` inside `runAsync` before comparing.

Sources: [image_test.dart](test/image_test.dart#L114-L128), [image_test.dart](test/image_test.dart#L338-L353)

| Aspect | Render Goldens | Image Goldens |
| :--- | :--- | :--- |
| Location | `render_golden_test.dart` | `image_test.dart` |
| Reference path | `assets/golden/render/` | `assets/images/golden/image_test/` |
| Skip conditions | web, Linux, CI, no fonts | web, Linux |
| Font dependency | Real Roboto + MaterialIcons | None (rasterized asset) |

Sources: [render_golden_test.dart](test/render_golden_test.dart#L153-L155), [image_test.dart](test/image_test.dart#L126-L128)

## The On-Device Integration Suite

Integration tests live in `example/integration_test/` and run against a real Flutter engine through the `integration_test` package. They exist to verify behaviors the headless tester cannot faithfully reproduce. The suite is built on `markdown_harness.dart`, which provides two minimal wrappers — `buildMarkdownApp` for the scrollable `Markdown` widget and `buildMarkdownBodyApp` for the non-scrolling `MarkdownBody` — deliberately isolating the widget under test from the example app's demo navigation so tests stay deterministic.

Sources: [markdown_harness.dart](example/integration_test/markdown_harness.dart#L8-L31), [example/pubspec.yaml](example/pubspec.yaml#L19-L23)

`app_render_test.dart` initializes the `IntegrationTestWidgetsFlutterBinding` and exercises five on-device scenarios that map directly to real user-facing guarantees.

| Scenario | What It Verifies |
| :--- | :--- |
| Link tap | Tapping link text fires `onTapLink` with the correct href |
| Long-document scroll | A below-the-fold sentinel is absent until a large drag builds it |
| GFM task list | Checkbox icons render for checked and unchecked items |
| Selectable text | Long-press surfaces the Material selection toolbar (Copy) |
| Example app launch | The demo app boots and lists its demos |

Sources: [app_render_test.dart](example/integration_test/app_render_test.dart#L16-L79)

The scroll test is especially instructive: it asserts the sentinel is `findsNothing` before the drag, proving the `ListView` lazily builds content, then `findsOneWidget` after an 8000-pixel drag — a genuinely on-device behavior. The selection test relies on the real engine to present the Copy toolbar, which the headless tester cannot show.

Sources: [app_render_test.dart](example/integration_test/app_render_test.dart#L33-L51), [app_render_test.dart](example/integration_test/app_render_test.dart#L63-L72)

## Running the Suites Locally

Two shell scripts orchestrate execution. `validate.sh` is the full local gate: it cleans, fetches packages, runs the formatter in check mode (`--set-exit-if-changed`), runs `flutter analyze`, and finally `flutter test` — which executes both the unit and golden suites in one pass. The `integration_test.sh` script `cd`s into `example/`, fetches packages, and runs `flutter test integration_test`, optionally targeting a specific device via the `ANDROID_DEVICE` environment variable and otherwise auto-selecting the single booted emulator.

Sources: [validate.sh](test/../validate.sh#L7-L27), [integration_test.sh](scripts/integration_test.sh#L4-L19)

```mermaid
flowchart LR
    subgraph Local Gate
      V["validate.sh"] --> V1["format --set-exit-if-changed"]
      V1 --> V2["flutter analyze"]
      V2 --> V3["flutter test<br/>(unit + golden)"]
    end
    subgraph Device Gate
      I["integration_test.sh"] --> I1["cd example && pub get"]
      I1 --> I2["flutter test integration_test<br/>-d ANDROID_DEVICE (optional)"]
    end
```

The formatting check itself is driven by `scripts/format.sh`, which formats all tracked Dart files at a 120-column page width (excluding generated files) and can fail the build when formatting drifts. Together these scripts mean a contributor can reproduce the entire local verification with a single command, and the integration suite with one more.

Sources: [format.sh](scripts/format.sh#L41-L52), [pubspec.yaml](pubspec.yaml#L46-L48)

## Where to Go Next

Having understood how the package is verified, continue with the surrounding engineering topics: [Continuous Integration and Tag-Triggered Publishing](14-continuous-integration-and-tag-triggered-publishing) explains how these suites are wired into automated CI and release automation, while [Inherited Issue Backlog and Triage Status](15-inherited-issue-backlog-and-triage-status) documents the outstanding work that the suite helps guard. To understand *what* the tests are protecting, revisit [Widget Layer and State Lifecycle Management](6-widget-layer-and-state-lifecycle-management) and [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction).