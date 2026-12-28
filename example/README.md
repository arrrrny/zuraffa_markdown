# zuraffa_markdown example

Demonstrates how to use the [`zuraffa_markdown`](../) package.

The example is a Flutter application built on
[`material_ui`](https://pub.dev/packages/material_ui) rather than the SDK's
deprecated `package:flutter/material.dart` — the same theme family the package
is designed to render in.

## Entry points

- `lib/main.dart` — the full demo gallery: one card per Markdown feature
  (minimal, basic, wrap alignment, custom syntax, emoji, tables, task lists,
  selection, and more). Each demo has three tabs: the rendered output, the raw
  Markdown source, and notes.
- `lib/material_ui_demo.dart` — the smallest possible proof: a single
  `material_ui` screen with no SDK `Theme` ancestor, rendering every supported
  construct.

## Run

```sh
flutter run                              # the demo gallery
flutter run -t lib/material_ui_demo.dart  # the minimal material_ui demo
```

## Test

```sh
flutter test --concurrency=2 test/example_verification_test.dart # REQ-01..REQ-08 offline
flutter test                                                     # all widget tests, no device needed
flutter test integration_test                                    # on-device tests (device/emulator)
```

## Verification Matrix (`EXAMPLE_PLAN.md`)

| ID | Feature Area | Public Surface | Status |
| -- | ------------ | -------------- | ------ |
| REQ-01 | Core Widgets & `material_ui` Rendering | `Markdown`, `MarkdownBody`, `MarkdownWidget` | PASS |
| REQ-02 | Styling & Base Themes | `MarkdownStyleSheet`, `MarkdownStyleSheetBaseTheme`, `MarkdownListItemCrossAxisAlignment` | PASS |
| REQ-03 | Builder Engine & Custom Builders | `MarkdownBuilder`, `MarkdownBuilderDelegate`, `MarkdownElementBuilder`, `MarkdownPaddingBuilder` | PASS |
| REQ-04 | Task Lists & Bullet Customization | `TaskListSyntax`, `MarkdownCheckboxBuilder`, `MarkdownBulletBuilder`, `MarkdownBulletParameters`, `BulletStyle` | PASS |
| REQ-05 | Syntax Highlighting | `SyntaxHighlighter`, `PatternSyntaxHighlighter`, `SyntaxHighlightRule` | PASS |
| REQ-06 | Links, Anchors & Media Builders | `MarkdownTapLinkCallback`, `MarkdownImageBuilder`, `MarkdownVideoBuilder` | PASS |
| REQ-07 | Text Selection & Cross-Block Joining | `NewlineJoiningSelectionDelegate`, `MarkdownOnSelectionChangedCallback` | PASS |
| REQ-08 | Zuraffa v8 Tokens & SDUI Slot | `ZfaMarkdownSlot`, `zfaMarkdownSlotName`, `registerZfaMarkdownSlots`, `zfaThemeTokensOf`, `zfaMarkdownStyleSheetOf` | PASS |

## Known Gaps & Workarounds

None.
