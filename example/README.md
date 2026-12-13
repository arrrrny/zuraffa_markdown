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
flutter test                             # widget tests, no device needed
flutter test integration_test            # on-device tests (device/emulator)
```
