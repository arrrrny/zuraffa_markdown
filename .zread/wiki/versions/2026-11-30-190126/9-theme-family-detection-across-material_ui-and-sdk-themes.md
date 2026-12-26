This page explains how `zuraffa_markdown` decides **which theme family** governs the styles it applies to rendered Markdown. Because the package targets both the modern `material_ui`/`cupertino_ui` libraries and the legacy Flutter SDK `MaterialApp`/`CupertinoApp` (deprecated as of Flutter 3.47 but still widely embedded), the renderer must silently and correctly resolve styles from *whichever* theme ancestor the host application actually inserted into the tree. The scope here is the detection and dispatch mechanism — the selector enum, the ancestor-widget discriminator, the paired factory constructors, and the platform-specific entry points — not the internal construction of the style sheet itself, which is covered separately.

## The Two Theme Families and the Detection Problem
The package deliberately reads from two parallel, mutually incompatible theme stacks. The **modern family** is `material_ui` (with `cupertino_ui` for Cupertino), while the **legacy family** is the Flutter SDK's own `flutter/material.dart` and `flutter/cupertino.dart`. Each family declares its *own* `ThemeData`, `TextTheme`, and `CupertinoThemeData` types, so a value obtained from one cannot be passed to a factory expecting the other. The dependency manifest pins both stacks side by side — `material_ui: ^1.11.1` and `cupertino_ui: ^1.1.7` against a `flutter: ">=3.47.0"` floor — and the SDK imports are explicitly annotated as deprecated-but-retained because applications that have not migrated still insert the SDK theme ancestors.

The core difficulty is that a naive null check cannot distinguish the families. As the source documents, `material_ui`'s `Theme.of` returns its *own built-in fallback* when it finds no `material_ui` ancestor, so a "did I find a theme?" test always succeeds and would silently hand back the wrong family's defaults — causing a legacy SDK app to lose its custom colours and typography. The detection strategy therefore cannot rely on the resolved value; it must inspect the widget tree structurally.

Sources: [_functions_io.dart](lib/src/_functions_io.dart#L7-L16), [style_sheet.dart](lib/src/style_sheet.dart#L5-L13), [pubspec.yaml](pubspec.yaml#L13-L22)

## The Base Theme Selector
Before any family detection occurs, the caller's intent is captured by the `MarkdownStyleSheetBaseTheme` enum, which has exactly three members: `material`, `cupertino`, and `platform`. The `platform` value means "Material on Android, Cupertino on iOS." This enum is threaded through the widget as `styleSheetTheme`, defaulting to `MarkdownStyleSheetBaseTheme.material` when the caller does not specify one.

The `platform` member is the only selector whose resolution is *environment-dependent*, and this is where the package splits its implementation. The `MarkdownWidget` imports `_functions_io.dart` normally but swaps to `_functions_web.dart` when `dart.library.js_interop` is available, a conditional import that lets the same public API behave correctly on native and web targets.

| Selector | Native (`_functions_io.dart`) | Web (`_functions_web.dart`) |
| --- | --- | --- |
| `material` | `_materialStyleSheet` | `_materialStyleSheet` |
| `cupertino` | `_cupertinoStyleSheet` | `_cupertinoStyleSheet` |
| `platform` | Cupertino only when `Platform.isIOS \|\| Platform.isMacOS` | Cupertino only when the user agent contains `Mac OS X` |

Sources: [widget.dart](lib/src/widget.dart#L138-L153), [widget.dart](lib/src/widget.dart#L13-L13), [_functions_io.dart](lib/src/_functions_io.dart#L69-L86), [_functions_web.dart](lib/src/_functions_web.dart#L73-L84)

## The Ancestor-Widget Discriminator
The heart of the mechanism is a structural test: rather than trusting a resolved theme value, the resolver asks the `BuildContext` whether a specific *ancestor widget type* exists. For the Material path it calls `context.findAncestorWidgetOfExactType<sdk_material.Theme>()`; if an SDK `Theme` is present, the app is on the legacy SDK `MaterialApp` and the SDK factory is used. Otherwise the tree must contain a `material_ui` `Theme`, and the modern factory is used. The Cupertino path mirrors this exactly with `sdk_cupertino.CupertinoTheme`.

The following diagram shows the decision flow for a single style resolution, from the caller's selector through to the concrete factory. The discriminator node is the pivotal branch — it is the only place where the two families diverge, and it is driven purely by ancestor presence rather than value inspection.

```mermaid
flowchart TD
    A["kFallbackStyle(context, baseTheme)"] --> B{baseTheme}
    B -->|material / default| M["_materialStyleSheet"]
    B -->|cupertino| C["_cupertinoStyleSheet"]
    B -->|platform| P{"Platform / UserAgent"}
    P -->|iOS / macOS / Mac OS X| C
    P -->|otherwise| M
    M --> MD{"sdk_material.Theme ancestor?"}
    MD -->|yes| MS["MarkdownStyleSheet.fromSdkTheme"]
    MD -->|no| MM["MarkdownStyleSheet.fromTheme"]
    C --> CD{"sdk_cupertino.CupertinoTheme ancestor?"}
    CD -->|yes| CS["MarkdownStyleSheet.fromSdkCupertinoTheme"]
    CD -->|no| CM["MarkdownStyleSheet.fromCupertinoTheme"]
```

A subtle but important property of this design is that the discriminator is *exact-type*. `findAncestorWidgetOfExactType` matches the precise runtime type, so an SDK `Theme` and a `material_ui` `Theme` — despite sharing the class name `Theme` — are never confused, because they are distinct types imported under distinct aliases (`sdk_material` vs `material_ui`).

Sources: [_functions_io.dart](lib/src/_functions_io.dart#L88-L107), [_functions_web.dart](lib/src/_functions_web.dart#L86-L105)

## Paired Factory Constructors over Shared Primitives
Each family has a matching pair of public factory constructors on `MarkdownStyleSheet`, and each pair delegates to a single private "parts" constructor. The public `fromTheme` (modern) and `fromSdkTheme` (legacy) both funnel into `_fromThemeParts`, while `fromCupertinoTheme` and `fromSdkCupertinoTheme` both funnel into `_fromCupertinoParts`. The rationale is stated directly in the source: although the two families declare incompatible `ThemeData` and `TextTheme` types, their *leaf* types — `TextStyle`, `Color`, `TextAlign`, `Brightness` — are shared `dart:ui` primitives, so the actual mapping logic is expressed **once** over those primitives instead of being duplicated across two incompatible theme types.

| Concern | Modern factory | Legacy SDK factory | Shared body |
| --- | --- | --- | --- |
| Material | `fromTheme` | `fromSdkTheme` | `_fromThemeParts` |
| Cupertino | `fromCupertinoTheme` | `fromSdkCupertinoTheme` | `_fromCupertinoParts` |
| Large Material | `largeFromTheme` | `largeFromSdkTheme` | `_largeFromThemeParts` |

The `large` variants form a third pair following the identical pattern, differing only in that they pull additional display/headline slots and emit larger heading fonts. This means the family-detection surface is fully orthogonal to the size variant: detection picks the family, and the caller's chosen constructor (regular vs large) picks the scale.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L108-L166), [style_sheet.dart](lib/src/style_sheet.dart#L221-L250), [style_sheet.dart](lib/src/style_sheet.dart#L325-L372)

## Resolution Flow at Build Time
Detection is not a one-time setup step; it runs every time the widget (re)parses its Markdown. During `_parseMarkdown`, the widget calls `kFallbackStyle(context, widget.styleSheetTheme)` to obtain the family-resolved base sheet, then merges any caller-supplied `styleSheet` on top of it before handing the result to the `MarkdownBuilder`. Because `kFallbackStyle` also re-applies `MediaQuery.textScalerOf(context)` to the result, the resolved sheet stays in sync with the ambient text-scaling environment on each rebuild.

```mermaid
sequenceDiagram
    participant W as MarkdownWidget
    participant F as kFallbackStyle
    participant D as Discriminator
    participant S as MarkdownStyleSheet
    W->>F: _parseMarkdown(context, styleSheetTheme)
    F->>D: select family (material/cupertino/platform)
    D-->>F: ancestor Theme type present?
    F->>S: fromSdkTheme / fromTheme (or Cupertino pair)
    S-->>F: base sheet
    F->>F: copyWith(textScaler)
    F-->>W: fallbackStyleSheet
    W->>S: fallbackStyleSheet.merge(widget.styleSheet)
    W->>W: build MarkdownBuilder(styleSheet)
```

Sources: [widget.dart](lib/src/widget.dart#L369-L391), [_functions_io.dart](lib/src/_functions_io.dart#L69-L86)

## Verification through the Theme Family Test Suite
The detection contract is pinned by `theme_family_test.dart`, which exercises each branch of the discriminator by pumping a real app of each family and asserting on the rendered leaf `TextStyle`. The tests confirm that a custom SDK `MaterialApp` theme (size 99, red) and a custom `material_ui` theme (size 42, blue) are each preserved rather than cross-contaminated, that an SDK `CupertinoApp` theme (size 55) survives, and that the `platform` selector resolves without throwing under either app. The leaf-style helper walks the first `RichText`'s `TextSpan` tree to extract the effective `fontSize` and `color`, giving a direct, value-level assertion that the correct family was selected.

| Test case | Family exercised | Selector | Assertion |
| --- | --- | --- | --- |
| SDK MaterialApp keeps its own theme | Legacy Material | default (material) | `size=99.0`, red |
| material_ui app keeps its own theme | Modern Material | default (material) | `size=42.0`, blue |
| SDK CupertinoApp keeps its own theme | Legacy Cupertino | `cupertino` | `size=55.0` |
| material_ui CupertinoTheme keeps its own theme | Modern Cupertino | `cupertino` | no exception thrown |
| platform base theme resolves | Legacy Material | `platform` | no exception thrown |

Sources: [theme_family_test.dart](test/theme_family_test.dart#L11-L100)

## Where to Go Next
Having established *how* the correct theme family is detected and dispatched, the natural continuation is the construction mechanics of the resolved sheet itself — how the shared "parts" bodies assemble every Markdown tag style, and how `copyWith` and `merge` layer caller overrides on top of the family-resolved base. Continue to [MarkdownStyleSheet Construction, Copying, and Merging](10-markdownstylesheet-construction-copying-and-merging). For the broader rendering context that consumes this resolved sheet, see [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction) and [Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics).