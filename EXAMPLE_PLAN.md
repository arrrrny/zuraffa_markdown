---
schema_version: 1
repo: arrrrny/zuraffa_markdown
layout: single-flutter
primary_package: zuraffa_markdown@8.0.0-dev.66
generated_from_commit: "1072755"
existing_example_status: partial
packages:
  - name: zuraffa_markdown
    path: .
    kind: flutter
    example_dir: example
    entrypoint: example/lib/main.dart
total_requirements: 8
---

# Example Plan — zuraffa_markdown

## 1. Package Mission, Ecosystem Role & Repo Rules

- **Mission**: `zuraffa_markdown` is a maintained Flutter Markdown renderer (continuation of `flutter_markdown_plus`) built for `material_ui` and Zuraffa v8 themes (`ZfaThemeScope` / `ZfaTheme` tokens) without requiring an SDK `package:flutter/material.dart` `Theme` ancestor, plus GFM, `relaxedEmphasis`, `noScroll`, in-page anchor links, pluggable `PatternSyntaxHighlighter`, cross-block text selection, and a `zuraffa.markdown` dynamic-UI slot.
- **Ecosystem role**: UI widget package depending on `markdown` (`^7.4.0`), `material_ui` (`^1.11.1`), `cupertino_ui` (`^1.1.7`), `path` (`^1.9.1`), and `zuraffa_ui` (`^8.0.0-dev.66`). Consumed by `zuraffa_commerce` (`ui.dart` barrel) and v8 dynamic-UI apps.
- **Package & barrel inventory**:
  - Single Flutter package: `zuraffa_markdown` (`8.0.0-dev.66`), supporting Android, iOS, web, macOS, Windows, and Linux.
  - Public barrel: `lib/zuraffa_markdown.dart` — **28 primary symbols**, 0 Zorphy companions, 0 CLI entrypoints.
- **Mandatory repo rules** (from `~/.agents/AGENTS.md` and `README.md`; repo has no `AGENTS.md`):
  - **No SDK `material.dart` coupling**: default style resolution must work under `material_ui` and `zuraffa_ui` trees with no SDK `Theme` ancestor.
  - **Test concurrency cap**: always run `flutter test --concurrency=2`.
  - **Formatting width**: `formatter.page_width: 120` in `pubspec.yaml`.
  - **Misfire rule**: stop on any real misfire, file an issue via `/oracle-create-issue` (against `arrrrny/zuraffa_markdown` or `arrrrny/zuraffa`), and record minimal isolated workarounds.
  - Spelling rule: GitHub owner is `arrrrny` (exactly four `r`s).

## 2. Current Example Audit & Pub.dev Compliance Gap

| Check | Current State | Required Target | Gap? |
| ----- | ------------- | --------------- | ---- |
| Example directory location | `example/` present at repo root | Pub.dev-discoverable `example/` at repo root | No |
| `example/pubspec.yaml` | Present (`zuraffa_markdown_example`), `publish_to: none`, `zuraffa_markdown: path: ../` (note: does not yet depend on `zuraffa_ui` for `REQ-08` slot/token demos) | `publish_to: none` + `path: ../` (+ `zuraffa_ui` path/version if demonstrating `ZfaTheme` directly) | **Yes** (minor) |
| `example/README.md` | Present (32 lines) documenting `lib/main.dart`, `lib/material_ui_demo.dart`, and test commands | Add full feature × surface × assertion table covering all 28 symbols including v8 slots | **Yes** |
| Entrypoint (`example/lib/main.dart`) | Present (24 Dart files, 2,547 lines total; also `lib/material_ui_demo.dart`, `lib/readme_excerpts.dart`, 12 feature demos, and `integration_test/`) | Self-verifying runnable demo + coverage of uncovered symbols | **Yes** |
| Headless verification test | `example/test/app_test.dart` exists (no `example_verification_test.dart`) | `example/test/example_verification_test.dart` asserting all 28 symbols offline under `flutter test --concurrency=2` | **Yes** |
| Primary API coverage | **11 / 28 primary symbols covered** (17 uncovered) | 28 / 28 primary symbols | **Yes** |

### Existing `example/` Coverage Summary

- **Already covered (11 symbols across 24 Dart files)**: `Markdown`, `MarkdownBody`, `MarkdownStyleSheet`, `SyntaxHighlightRule`, `PatternSyntaxHighlighter`, `MarkdownTapLinkCallback`, `MarkdownBulletParameters`, `BulletStyle`, `SyntaxHighlighter`, `MarkdownElementBuilder`, `MarkdownPaddingBuilder`.
- **Uncovered (17 symbols)**: `MarkdownBuilderDelegate`, `MarkdownBuilder`, `NewlineJoiningSelectionDelegate`, `MarkdownOnSelectionChangedCallback`, `MarkdownImageBuilder`, `MarkdownVideoBuilder`, `MarkdownCheckboxBuilder`, `MarkdownBulletBuilder`, `MarkdownStyleSheetBaseTheme`, `MarkdownListItemCrossAxisAlignment`, `MarkdownWidget`, `TaskListSyntax`, `ZfaMarkdownSlot`, `zfaMarkdownSlotName`, `registerZfaMarkdownSlots`, `zfaThemeTokensOf`, `zfaMarkdownStyleSheetOf`.

## 3. Execution & Verification Harness

```bash
cd example
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test --concurrency=2 test/example_verification_test.dart
```

- **Exit-code & output contract**: Prints `[PASS] REQ-XX: <title>` for each requirement, `[WORKAROUND arrrrny/<repo>#N]` or `[BLOCKED arrrrny/<repo>#N]` if an issue was filed, and ends with `ALL CHECKS PASSED` (exit 0). Any unexpected assertion failure exits non-zero.
- **Offline determinism strategy**: All tests execute headlessly under `flutter test --concurrency=2`. Network image URLs are intercepted via custom `MarkdownImageBuilder` / `HttpOverrides` fakes returning bundled/in-memory PNG bytes; `resource:` images load from `example/assets/`; `ZfaMarkdownSlot` renders through an in-memory `ZfaWidgetRegistry.defaultRegistry()`. Zero network requests or simulators required.

## 4. Exhaustive Requirements Matrix

| ID | Package / Barrel | Feature Area | Public Surface | Core Assertions | Status |
| -- | ---------------- | ------------ | -------------- | --------------- | ------ |
| REQ-01 | `zuraffa_markdown` / `zuraffa_markdown.dart` | Core Widgets & `material_ui` Rendering | `Markdown`, `MarkdownBody`, `MarkdownWidget` | Renders under `material_ui` without SDK `Theme`, honors `noScroll`, `softLineBreak`, `relaxedEmphasis`, and RTL | PENDING |
| REQ-02 | `zuraffa_markdown` / `zuraffa_markdown.dart` | Styling & Base Themes | `MarkdownStyleSheet`, `MarkdownStyleSheetBaseTheme`, `MarkdownListItemCrossAxisAlignment` | All base themes, `copyWith`, blockquote light/dark adaptation, and list item cross-axis alignment work | PENDING |
| REQ-03 | `zuraffa_markdown` / `zuraffa_markdown.dart` | Builder Engine & Custom Builders | `MarkdownBuilder`, `MarkdownBuilderDelegate`, `MarkdownElementBuilder`, `MarkdownPaddingBuilder` | Direct AST build via `MarkdownBuilder` + custom delegate/element/padding builders including `hr` tag | PENDING |
| REQ-04 | `zuraffa_markdown` / `zuraffa_markdown.dart` | Task Lists & Bullet Customization | `TaskListSyntax`, `MarkdownCheckboxBuilder`, `MarkdownBulletBuilder`, `MarkdownBulletParameters`, `BulletStyle` | Parses GFM task lists (`[x]`/`[ ]`), invokes custom checkbox & bullet builders with exact parameters | PENDING |
| REQ-05 | `zuraffa_markdown` / `zuraffa_markdown.dart` | Syntax Highlighting | `SyntaxHighlighter`, `PatternSyntaxHighlighter`, `SyntaxHighlightRule` | Rule priority prevents overlap, preserves exact code text, supports custom `SyntaxHighlighter` | PENDING |
| REQ-06 | `zuraffa_markdown` / `zuraffa_markdown.dart` | Links, Anchors & Media Builders | `MarkdownTapLinkCallback`, `MarkdownImageBuilder`, `MarkdownVideoBuilder` | In-page anchors scroll without firing `onTapLink` (unless `anchorLinks: false`); query params preserved; custom image/video builders invoked offline | PENDING |
| REQ-07 | `zuraffa_markdown` / `zuraffa_markdown.dart` | Text Selection & Cross-Block Joining | `NewlineJoiningSelectionDelegate`, `MarkdownOnSelectionChangedCallback` | Multi-block selection, `joinSelectedBlocks`, `contextMenuBuilder`, and `SelectionArea` integration preserve separators | PENDING |
| REQ-08 | `zuraffa_markdown` / `zuraffa_markdown.dart` | Zuraffa v8 Tokens & SDUI Slot | `ZfaMarkdownSlot`, `zfaMarkdownSlotName`, `registerZfaMarkdownSlots`, `zfaThemeTokensOf`, `zfaMarkdownStyleSheetOf` | Registers `zuraffa.markdown` slot, derives style sheet from `ZfaThemeScope` tokens, renders `SlotUiNode` offline | PENDING |

### REQ-01: Core Widgets & `material_ui` Rendering

- **Package & Barrel(s)**: `zuraffa_markdown` — `package:zuraffa_markdown/zuraffa_markdown.dart`
- **Target Example File(s)**: `example/lib/material_ui_demo.dart`, `example/lib/demos/*.dart`, `example/test/example_verification_test.dart`
- **Public Surface Covered**: `Markdown`, `MarkdownBody`, `MarkdownWidget`
- **Scenario to Implement**: Render `Markdown` (both scrollable and `noScroll: true`), `MarkdownBody`, and a custom `MarkdownWidget` subclass inside a pure `material_ui` `MaterialApp` (no SDK `Theme`), exercising GFM headings, tables, footnotes, emoji (`:smiley:` + Unicode), `softLineBreak`, `relaxedEmphasis` (Korean/Japanese particle suffix), preserved blank lines, and `Directionality(textDirection: TextDirection.rtl)`.
- **Assertions Required**:
  - Zero `No Theme widget found` errors under `material_ui`.
  - `Markdown(noScroll: true)` lays out inside an enclosing `SingleChildScrollView` without unbounded height exceptions.
  - `relaxedEmphasis: true` renders `**"책 5권"**처럼` strong without literal `**` markers.
  - RTL subtree aligns block text and list markers to the right edge.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `MarkdownWidget` abstract contract can be subclassed cleanly by external consumers.
  - Verify inline HTML tags (e.g., `<br />`) do not crash rendering.

### REQ-02: Styling & Base Themes

- **Package & Barrel(s)**: `zuraffa_markdown` — `package:zuraffa_markdown/zuraffa_markdown.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `MarkdownStyleSheet`, `MarkdownStyleSheetBaseTheme`, `MarkdownListItemCrossAxisAlignment`
- **Scenario to Implement**: Build style sheets with every `MarkdownStyleSheetBaseTheme` value (`material`, `cupertino`, `platform`) in both light and dark modes, apply `copyWith` overrides for headings/code/tables/blockquotes, and render multi-line list items with every `MarkdownListItemCrossAxisAlignment` value.
- **Assertions Required**:
  - `MarkdownStyleSheet.fromTheme` and `copyWith` produce expected font/padding values.
  - Blockquote default styling adapts between light and dark themes.
  - Every `MarkdownListItemCrossAxisAlignment` enum value renders cleanly.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check whether `MarkdownStyleSheetBaseTheme.cupertino` works cleanly with `cupertino_ui` / `material_ui` without SDK `Material` lookup failures.

### REQ-03: Builder Engine & Custom Builders

- **Package & Barrel(s)**: `zuraffa_markdown` — `package:zuraffa_markdown/zuraffa_markdown.dart`
- **Target Example File(s)**: `example/lib/demos/custom_block_markdown_demo.dart`, `example/test/example_verification_test.dart`
- **Public Surface Covered**: `MarkdownBuilder`, `MarkdownBuilderDelegate`, `MarkdownElementBuilder`, `MarkdownPaddingBuilder`
- **Scenario to Implement**: Instantiate `MarkdownBuilder` directly with a custom `MarkdownBuilderDelegate` to build widget trees from `markdown` AST nodes; supply custom `MarkdownElementBuilder` and `MarkdownPaddingBuilder` entries (including custom tag and `hr` tag).
- **Assertions Required**:
  - `MarkdownBuilder.build` produces non-empty widgets matching parsed AST nodes.
  - Custom `hr` element and padding builders override the default horizontal rule cleanly.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check whether `MarkdownBuilderDelegate` exposes all required hooks without forcing `src/` imports.

### REQ-04: Task Lists & Bullet Customization

- **Package & Barrel(s)**: `zuraffa_markdown` — `package:zuraffa_markdown/zuraffa_markdown.dart`
- **Target Example File(s)**: `example/lib/demos/custom_bullet_list_demo.dart`, `example/test/example_verification_test.dart`
- **Public Surface Covered**: `TaskListSyntax`, `MarkdownCheckboxBuilder`, `MarkdownBulletBuilder`, `MarkdownBulletParameters`, `BulletStyle`
- **Scenario to Implement**: Parse a GFM document with nested ordered, unordered, and task list items using `TaskListSyntax` explicitly in a custom `ExtensionSet`; render custom checkboxes via `MarkdownCheckboxBuilder` and custom bullets via `MarkdownBulletBuilder` inspecting `MarkdownBulletParameters` (`index`, `nestLevel`, `style`) across all `BulletStyle` values.
- **Assertions Required**:
  - Checked (`[x]`) and unchecked (`[ ]`) tasks invoke `MarkdownCheckboxBuilder` with `true`/`false`.
  - `MarkdownBulletBuilder` receives accurate `nestLevel` and `BulletStyle` values.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check nested task lists inside blockquotes or ordered lists for duplicate/lost checkboxes.

### REQ-05: Syntax Highlighting

- **Package & Barrel(s)**: `zuraffa_markdown` — `package:zuraffa_markdown/zuraffa_markdown.dart`
- **Target Example File(s)**: `example/lib/demos/syntax_highlighter_demo.dart`, `example/test/example_verification_test.dart`
- **Public Surface Covered**: `SyntaxHighlighter`, `PatternSyntaxHighlighter`, `SyntaxHighlightRule`
- **Scenario to Implement**: Render fenced and inline code blocks with `PatternSyntaxHighlighter` using overlapping `SyntaxHighlightRule` entries (comments, strings, keywords) plus a custom `SyntaxHighlighter` implementation.
- **Assertions Required**:
  - Earlier rules win on overlapping ranges and the joined plain text matches the input code byte-for-byte.
  - Inline code spans are not passed to `syntaxHighlighter`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check empty fenced code blocks and trailing-newline code blocks for range exceptions.

### REQ-06: Links, Anchors & Media Builders

- **Package & Barrel(s)**: `zuraffa_markdown` — `package:zuraffa_markdown/zuraffa_markdown.dart`
- **Target Example File(s)**: `example/lib/demos/link_parameters_demo.dart`, `example/test/example_verification_test.dart`
- **Public Surface Covered**: `MarkdownTapLinkCallback`, `MarkdownImageBuilder`, `MarkdownVideoBuilder`
- **Scenario to Implement**: Render a document with heading anchors (`#developer-tools` and duplicate headings generating `-1`), percent-encoded query-parameter links (`app://reports?id=42&tab=summary`), `resource:` asset images, a fake network image, and a video element handled by `MarkdownVideoBuilder`.
- **Assertions Required**:
  - Tapping a matching in-page anchor does NOT invoke `onTapLink` when `anchorLinks: true` (default) and DOES invoke it when `anchorLinks: false`.
  - Query parameters round-trip verbatim through `MarkdownTapLinkCallback`.
  - Custom `MarkdownImageBuilder` and `MarkdownVideoBuilder` are invoked offline without real HTTP calls.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check whether `MarkdownVideoBuilder` is wired for both `video` tags/extensions or requires a custom `ExtensionSet`.

### REQ-07: Text Selection & Cross-Block Joining

- **Package & Barrel(s)**: `zuraffa_markdown` — `package:zuraffa_markdown/zuraffa_markdown.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `NewlineJoiningSelectionDelegate`, `MarkdownOnSelectionChangedCallback`
- **Scenario to Implement**: Render multi-paragraph selectable Markdown (`selectable: true`) with `onSelectionChanged`, custom `contextMenuBuilder`, and inside a `SelectionArea` with `joinSelectedBlocks: true`; directly exercise `NewlineJoiningSelectionDelegate`.
- **Assertions Required**:
  - `MarkdownOnSelectionChangedCallback` fires when the Markdown owns the selection surface.
  - `NewlineJoiningSelectionDelegate` preserves block newline separators across joined blocks.
  - `contextMenuBuilder` keeps per-block selectable rendering when no ancestor `SelectionArea` owns selection.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `selectable: true` nested inside `SelectionArea` joins cleanly without throwing duplicate selection-region errors.

### REQ-08: Zuraffa v8 Tokens & Dynamic-UI Slot Integration

- **Package & Barrel(s)**: `zuraffa_markdown` — `package:zuraffa_markdown/zuraffa_markdown.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `ZfaMarkdownSlot`, `zfaMarkdownSlotName`, `registerZfaMarkdownSlots`, `zfaThemeTokensOf`, `zfaMarkdownStyleSheetOf`
- **Scenario to Implement**: Mount a `ZfaThemeScope` (from `zuraffa_ui/dynamic_ui.dart`), inspect resolved tokens via `zfaThemeTokensOf`, derive a stylesheet via `zfaMarkdownStyleSheetOf`, register slots via `registerZfaMarkdownSlots(ZfaWidgetRegistry.defaultRegistry())`, and render a `SlotUiNode` with `slotName: zfaMarkdownSlotName` (`zuraffa.markdown`) as well as `ZfaMarkdownSlot` directly.
- **Assertions Required**:
  - `zfaMarkdownSlotName` equals `'zuraffa.markdown'`.
  - `zfaMarkdownStyleSheetOf` derives colors/typography from `ZfaThemeScope` tokens (and handles absent scope gracefully).
  - `registerZfaMarkdownSlots` handles missing/invalid `data` param safely without crashing the renderer.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check whether `example/pubspec.yaml` needs `zuraffa_ui` added to exercise `ZfaThemeScope` / `ZfaWidgetRegistry` directly.
  - Verify `selectable` param on `SlotUiNode` propagates into `ZfaMarkdownSlot`.

## 5. Public API Coverage Accounting

| Package | Barrel | Total Symbols | Primary Symbols | Zorphy Companions (Parents) | Covered by REQs | Unaccounted |
| ------- | ------ | ------------- | --------------- | --------------------------- | --------------- | ----------- |
| `zuraffa_markdown` | `zuraffa_markdown.dart` | 28 | 28 | 0 (0) | `REQ-01..REQ-08` | `0` |

## 6. Gap & Workaround Log

| Req ID | Owning Repo | Misfire Summary | Issue (`/oracle-create-issue`) | Workaround / Status |
| ------ | ----------- | --------------- | ------------------------------ | ------------------- |
