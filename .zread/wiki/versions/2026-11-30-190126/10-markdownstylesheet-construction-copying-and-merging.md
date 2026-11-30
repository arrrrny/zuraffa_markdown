`MarkdownStyleSheet` serves as the central style schema in `zuraffa_markdown`, translating abstract Markdown tags and layout primitives into concrete Flutter `TextStyle`, `EdgeInsets`, `Decoration`, `TableBorder`, and `WrapAlignment` values. Understanding how a style sheet is **constructed** from themes or explicit parameters, **copied** with selective overrides, and **merged** with fallback defaults is essential for building predictable, theme-consistent Markdown interfaces without triggering unnecessary widget rebuilds. This page dissects the internal architecture of `MarkdownStyleSheet`, contrasting its named property slots with its internal tag map, detailing the mathematical and conditional rules of `copyWith` and `merge`, and tracing how the resolved sheet propagates into the widget builder.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L15-L106), [zuraffa_markdown.dart](lib/zuraffa_markdown.dart#L8-L10)

## Dual Representation: Named Properties and the Internal Tag Map

At the architectural core of `MarkdownStyleSheet` lies a **dual-representation model** that balances developer ergonomics with generic AST traversal. The primary constructor accepts strongly-typed named parameters for every supported Markdown element and layout attribute—such as `a`, `p`, `code`, `h1` through `h6`, `em`, `strong`, `del`, `blockquote`, `img`, `checkbox`, `listBullet`, `tableHead`, and `tableBody`—alongside non-text layout properties including block spacing (`blockSpacing`), list indentation (`listIndent`), per-element padding (`pPadding`, `h1Padding`–`h6Padding`, `listBulletPadding`, `tablePadding`, `tableCellsPadding`, `blockquotePadding`, `codeblockPadding`), container decorations (`tableCellsDecoration`, `blockquoteDecoration`, `codeblockDecoration`, `horizontalRuleDecoration`), and wrap alignments (`textAlign`, `h1Align`–`h6Align`, `unorderedListAlign`, `orderedListAlign`, `blockquoteAlign`, `codeblockAlign`). While these named fields provide type safety and discoverability for application developers, the AST walker in `MarkdownBuilder` operates over dynamic HTML-style tag strings (`"p"`, `"h1"`, `"li"`, `"pre"`, `"td"`, etc.). To bridge these two paradigms without repetitive conditional logic during tree traversal, the constructor simultaneously populates an internal map `_styles` (`Map<String, TextStyle?>`) exposed publicly via the getter `Map<String, TextStyle?> get styles => _styles`.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L18-L106), [style_sheet.dart](lib/src/style_sheet.dart#L644-L826)

A critical architectural detail of `_styles` is its **slot aliasing**: multiple Markdown tags intentionally share a single named `TextStyle` field. Specifically, both unordered/ordered list items (`'li'`) and unhighlighted preformatted blocks (`'pre'`) as well as table containers (`'table'`) resolve to the base paragraph style `p`, while table header cells (`'th'`) resolve to `tableHead` and both table rows (`'tr'`) and standard cells (`'td'`) resolve to `tableBody`. Furthermore, because `_styles` is a mutable `Map` instance held by reference inside `MarkdownStyleSheet` (annotated with `// ignore: avoid_equals_and_hash_code_on_mutable_classes`), callers who mutate `sheet.styles['tag']` directly alter the map in place, whereas calling `copyWith` or `merge` constructs a brand-new `MarkdownStyleSheet` instance and rebuilds `_styles` from scratch via the main constructor.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L85-L106), [style_sheet.dart](lib/src/style_sheet.dart#L824-L829), [builder.dart](lib/src/builder.dart#L295-L297)

The following table contrasts the named property API used by application code with the internal tag-keyed map consumed by `MarkdownBuilder`:

| Named Property Field(s) | Internal `_styles` Tag Keys | Primary Consumer in `MarkdownBuilder` |
| --- | --- | --- |
| `p` | `'p'`, `'li'`, `'pre'`, `'table'` | Inline style initialization, strut fallback, custom element `visitText` |
| `h1` – `h6` | `'h1'`, `'h2'`, `'h3'`, `'h4'`, `'h5'`, `'h6'` | Block inline style lookup and per-header `WrapAlignment` / `EdgeInsets` |
| `a`, `em`, `strong`, `del` | `'a'`, `'em'`, `'strong'`, `'del'` | Nested inline `TextStyle.merge` during `visitElementBefore` |
| `blockquote` | `'blockquote'` | Inline text style when `_isInBlockquote` is true |
| `img` | `'img'` | Inline image text/caption styling |
| `tableHead` | `'th'` | Table header cell text style and cell padding/decoration fallback |
| `tableBody` | `'tr'`, `'td'` | Table body cell text style |
| `code` | `'code'` | Inline code text style and `SyntaxHighlighter` / `formatText` base style |
| `checkbox`, `listBullet` | *(Direct field access only)* | Checkbox icon sizing/coloring and list bullet glyph styling |

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L85-L106), [builder.dart](lib/src/builder.dart#L349-L363), [builder.dart](lib/src/builder.dart#L644-L690), [builder.dart](lib/src/builder.dart#L720-L726)

## Construction Pathway 1: Explicit Constructor and TextScaler Normalization

When constructing a `MarkdownStyleSheet` directly via `MarkdownStyleSheet({...})`, every text, padding, decoration, and alignment parameter is optional and defaults to `null`—with two structural exceptions: `tableVerticalAlignment` defaults to `TableCellVerticalAlignment.middle`, and all ten `WrapAlignment` fields (`textAlign`, `h1Align`–`h6Align`, `unorderedListAlign`, `orderedListAlign`, `blockquoteAlign`, `codeblockAlign`) default to `WrapAlignment.start`. Because unset fields remain `null` in an explicit sheet, a bare `MarkdownStyleSheet()` acts as an **empty overlay** that can be merged onto a theme-derived fallback without overwriting any fallback values except `tableVerticalAlignment` and the `WrapAlignment` fields.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L18-L75), [widget.dart](lib/src/widget.dart#L369-L371)

The primary constructor also enforces a **mutually exclusive invariant** between the modern `TextScaler? textScaler` parameter and the deprecated `double? textScaleFactor` parameter. An `assert` prohibits specifying both simultaneously, and the initializer list automatically converts any non-null `textScaleFactor` into `TextScaler.linear(textScaleFactor)`. Internally, only `textScaler` is consumed by the rendering widgets, while `textScaleFactor` is retained on the instance solely for backward compatibility when initialized via the deprecated parameter.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L74-L84), [test/style_sheet_test.dart](test/style_sheet_test.dart#L282-L296)

## Construction Pathway 2: Theme-Derived Factory Constructors over Shared Primitives

While ancestor theme detection across `material_ui` and the Flutter SDK is detailed in [Theme Family Detection across material_ui and SDK Themes](9-theme-family-detection-across-material_ui-and-sdk-themes), the factory constructors themselves perform the **systematic mapping of theme typography and color tokens into concrete Markdown styles**. All public theme factories delegate to private `_*Parts` factory constructors (`_fromThemeParts`, `_largeFromThemeParts`, and `_fromCupertinoParts`) that operate exclusively on shared `dart:ui` and `material_ui` leaf types (`TextStyle?`, `Color`, `Brightness`). Every theme-derived factory asserts that the base body text style has a non-null `fontSize` (`bodyMedium?.fontSize != null` or `textStyle.fontSize != null`), guaranteeing that relative font scaling (such as `0.85x` for inline code or additive `+10`…`+2` increments for headers) can be computed deterministically.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L108-L166), [style_sheet.dart](lib/src/style_sheet.dart#L221-L251), [style_sheet.dart](lib/src/style_sheet.dart#L325-L389)

In standard Material construction (`_fromThemeParts`), the theme's `bodyMedium` serves as the foundational text style across `p`, `blockquote`, `img`, `listBullet`, and `tableBody`, while `headlineSmall`, `titleLarge`, `titleMedium`, and `bodyLarge` populate `h1`–`h6`. Inline code (`code`) is derived by copying `bodyMedium` with `fontFamily: 'monospace'`, `backgroundColor: cardColor`, and `fontSize: body.fontSize! * 0.85`. By contrast, the **large Material variant** (`_largeFromThemeParts`, exposed via `largeFromTheme` and `largeFromSdkTheme`) keeps body and inline styles identical to the standard variant but shifts the heading scale upward to pull from `displayMedium` (`h1`), `displaySmall` (`h2`), `headlineMedium` (`h3`), `headlineSmall` (`h4`), `titleLarge` (`h5`), and `titleMedium` (`h6`).

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L154-L219), [style_sheet.dart](lib/src/style_sheet.dart#L373-L441), [test/style_sheet_test.dart](test/style_sheet_test.dart#L115-L179), [test/style_sheet_test.dart](test/style_sheet_test.dart#L205-L219)

Cupertino construction (`_fromCupertinoParts`) operates from a single base `textStyle` (`theme.textTheme.textStyle`) and branches its color and border palette dynamically based on `Brightness`. Link color (`a`) switches between `CupertinoColors.link.darkColor` and `CupertinoColors.link.color`, while headings (`h1`–`h6`) all apply `FontWeight.w500` with descending additive font-size offsets (`+10`, `+8`, `+6`, `+4`, `+2`, and `+0`). Structural decorations in Cupertino mode—table borders, table cell backgrounds, blockquote backgrounds and left borders, codeblock backgrounds, and horizontal rules—select between `.darkColor` and `.color` variants of `CupertinoColors.systemGrey6` and `CupertinoColors.systemGrey4`.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L246-L323), [test/style_sheet_test.dart](test/style_sheet_test.dart#L34-L113)

The table below summarizes the structural and decorative defaults established by each shared theme-parts factory:

| Style / Layout Attribute | Standard Material (`_fromThemeParts`) | Large Material (`_largeFromThemeParts`) | Cupertino (`_fromCupertinoParts`) |
| --- | --- | --- | --- |
| **Heading Sources (`h1`–`h6`)** | `headlineSmall`, `titleLarge`, `titleMedium`, `bodyLarge` ×3 | `displayMedium`, `displaySmall`, `headlineMedium`, `headlineSmall`, `titleLarge`, `titleMedium` | `textStyle` with `w500` and `+10`…`+0` size |
| **Inline Code (`code`)** | `body` + `monospace` (`0.85×`), `backgroundColor: cardColor` | `body` + `monospace` (`0.85×`), `backgroundColor: cardColor` | `textStyle` + `monospace` (`0.85×`) |
| **Block & List Spacing** | `blockSpacing: 8.0`, `listIndent: 24.0` | `blockSpacing: 8.0`, `listIndent: 24.0` | `blockSpacing: 8`, `listIndent: 24` |
| **Blockquote Padding & Decoration** | `symmetric(h: 12, v: 4)`, `surfaceContainerHighest` bg, 3px radius, 3px left border (`colorSchemePrimary`) | Same as Standard Material | `all(16)`, `systemGrey6` bg, 4px left border (`systemGrey4`) |
| **Codeblock Padding & Decoration** | `all(8.0)`, `cardColor ?? fallbackCardColor` bg, 2px radius | Same as Standard Material | `all(8)`, `systemGrey6` bg, 0 radius |
| **Table Cell Padding & Decoration** | `fromLTRB(16, 8, 16, 8)`, empty `BoxDecoration`, `dividerColor` border | Same as Standard Material | `fromLTRB(16, 8, 16, 8)`, `systemGrey6` bg, `separator` border (width 0) |
| **Horizontal Rule Decoration** | Top border width `5.0` (`dividerColor`) | Top border width `5.0` (`dividerColor`) | Top border (`systemGrey4`, default width) |

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L169-L218), [style_sheet.dart](lib/src/style_sheet.dart#L252-L322), [style_sheet.dart](lib/src/style_sheet.dart#L391-L440)

## Construction Pathway 3: Runtime Fallback Resolution (`kFallbackStyle`)

At runtime, `MarkdownWidget` does not require the caller to supply a `styleSheet`. Instead, during `_parseMarkdown()`, the widget invokes `kFallbackStyle(context, widget.styleSheetTheme)` to synthesize a baseline style sheet from the active widget tree. A key step inside `kFallbackStyle` (in both `_functions_io.dart` and `_functions_web.dart`) is that after resolving the platform-appropriate theme sheet, it immediately calls `.copyWith(textScaler: MediaQuery.textScalerOf(context))`. This guarantees that ambient user accessibility text-scaling settings from `MediaQuery` are automatically embedded into the fallback sheet before any user-provided `styleSheet` is merged on top.

Sources: [widget.dart](lib/src/widget.dart#L369-L371), [_functions_io.dart](lib/src/_functions_io.dart#L69-L86), [_functions_web.dart](lib/src/_functions_web.dart#L73-L84)

## Copying Mechanics (`copyWith`): Null-Coalescing and Scaler Reset Rules

The `copyWith` method provides a non-destructive mechanism for deriving a modified `MarkdownStyleSheet` from an existing instance by overriding only the parameters explicitly supplied by the caller. For the vast majority of properties, `copyWith` applies standard Dart null-coalescing (`param ?? this.param`), preserving the receiver's value whenever the corresponding argument is omitted (`null`). However, two precise behavioral exceptions distinguish `copyWith` from a naive field-by-field clone.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L443-L571)

First, **`tableScrollbarThumbVisibility` uses direct assignment rather than null-coalescing**. On line 545 of `style_sheet.dart`, `copyWith` passes `tableScrollbarThumbVisibility: tableScrollbarThumbVisibility` instead of `tableScrollbarThumbVisibility ?? this.tableScrollbarThumbVisibility`. Consequently, invoking `copyWith()` without explicitly passing `tableScrollbarThumbVisibility` resets that property to `null` on the resulting copy. Second, **`textScaler` and `textScaleFactor` enforce mutual-exclusion replacement**: if either `textScaler` or `textScaleFactor` is provided to `copyWith`, the other is explicitly set to `null` (and if `textScaleFactor` is provided, `textScaler` is derived as `TextScaler.linear(textScaleFactor)`), preventing stale scaler values from surviving an override.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L508-L512), [style_sheet.dart](lib/src/style_sheet.dart#L545-L570), [test/style_sheet_test.dart](test/style_sheet_test.dart#L298-L316)

| Operation on `sheet.copyWith(...)` | General Fields (`p`, `pPadding`, `h1`, `blockSpacing`, `blockquoteDecoration`, etc.) | `tableScrollbarThumbVisibility` | `textScaler` / `textScaleFactor` |
| --- | --- | --- | --- |
| **Argument omitted (`null`)** | Retains `this.<field>` (`arg ?? this.<field>`) | **Resets to `null`** (overwritten by `null`) | Retains both `this.textScaler` and `this.textScaleFactor` |
| **Argument provided (`textScaler`)** | Overwrites `this.<field>` with argument | Overwrites with argument | Sets `textScaler` to argument; resets `textScaleFactor` to `null` |
| **Argument provided (`textScaleFactor`)** | Overwrites `this.<field>` with argument | Overwrites with argument | Sets `textScaleFactor` to argument and `textScaler` to `TextScaler.linear(arg)` |

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L508-L570), [test/style_sheet_test.dart](test/style_sheet_test.dart#L298-L316)

## Merging Mechanics (`merge`): Hierarchical Text Composition vs. Whole-Value Override

While `copyWith` overrides properties on a single sheet, `merge(MarkdownStyleSheet? other)` composes two sheets together—most prominently in `_MarkdownWidgetState._parseMarkdown()`, where `fallbackStyleSheet.merge(widget.styleSheet)` layers the caller's optional `styleSheet` over the theme-derived fallback. `merge` begins with a **null short-circuit** (`if (other == null) return this;`), allowing callers to pass a nullable `styleSheet` directly without conditional branching, and then delegates the heavy lifting to `copyWith`.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L573-L579), [widget.dart](lib/src/widget.dart#L369-L371)

Inside its call to `copyWith`, `merge` applies two distinct composition rules depending on the field type. For the fifteen `TextStyle?` fields (`a`, `p`, `code`, `h1`–`h6`, `em`, `strong`, `del`, `blockquote`, `img`, `checkbox`, `listBullet`, `tableHead`, `tableBody`), `merge` invokes Flutter's **`TextStyle.merge`** (`this.<field>!.merge(other.<field>)`). Because `TextStyle.merge` overlays only the non-null properties of `other` onto `this`, a partial text style in `other`—such as `TextStyle(color: Colors.red)`—inherits all unspecified typographic attributes (`fontSize`, `fontFamily`, `fontWeight`, etc.) from the base sheet. By contrast, for all non-`TextStyle` fields (paddings, decorations, spacings, alignments, `tableColumnWidth`, `tableBorder`, `textScaler`, and `superscriptFontFeatureTag`), `merge` passes `other.<field>` directly into `copyWith`, meaning any non-null value in `other` **replaces** the base value as a whole unit, while null values in `other` preserve the base value.

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L580-L641), [test/style_sheet_test.dart](test/style_sheet_test.dart#L181-L193)

The following Mermaid diagram illustrates the end-to-end lifecycle of `MarkdownStyleSheet` construction, copying, and merging within `MarkdownWidget`:

```mermaid
flowchart TD
    A["MarkdownWidget._parseMarkdown()"] --> B["kFallbackStyle(context, styleSheetTheme)"]
    B --> C["Theme Factory (_fromThemeParts / _largeFromThemeParts / _fromCupertinoParts)"]
    C --> D["fallbackStyleSheet.copyWith(textScaler: MediaQuery.textScalerOf(context))"]
    D --> E{"fallbackStyleSheet.merge(widget.styleSheet)"}
    E -->|widget.styleSheet == null| F["Return fallbackStyleSheet"]
    E -->|widget.styleSheet != null| G["Invoke copyWith over fallbackStyleSheet"]
    G --> H["TextStyle fields: this.field!.merge(other.field)"]
    G --> I["Non-TextStyle fields: other.field ?? this.field"]
    H --> J["Resolved MarkdownStyleSheet"]
    I --> J
    F --> J
    J --> K["MarkdownBuilder(styleSheet)"]
```

Sources: [widget.dart](lib/src/widget.dart#L369-L392), [_functions_io.dart](lib/src/_functions_io.dart#L69-L86), [style_sheet.dart](lib/src/style_sheet.dart#L443-L642)

## Value Equality, Hash Codes, and Rebuild Stability

`MarkdownStyleSheet` implements structural value equality via `operator ==` and `hashCode` (`Object.hashAll`) across 52 configuration fields. This value-semantic contract is directly leveraged by `_MarkdownWidgetState.didUpdateWidget`, which triggers a full Markdown re-parse only when `widget.data != oldWidget.data || widget.styleSheet != oldWidget.styleSheet`. Because two separately constructed sheets from the same `ThemeData` compare equal (and produce identical hash codes), passing a freshly instantiated `MarkdownStyleSheet.fromTheme(Theme.of(context))` on every widget rebuild does not force redundant AST re-parsing. Notably, the `==` and `hashCode` implementations compare `textScaler`, `textAlign`, and all padding/decoration fields, while omitting the deprecated `textScaleFactor` and `tableScrollbarThumbVisibility` (due to the latter's reset behavior in `copyWith` and the class's mutable `_styles` map).

Sources: [style_sheet.dart](lib/src/style_sheet.dart#L828-L956), [widget.dart](lib/src/widget.dart#L355-L361), [test/style_sheet_test.dart](test/style_sheet_test.dart#L16-L32)

## Consumption in `MarkdownBuilder`: Tag Lookup, Inline Cascading, and Strut Stabilization

Once resolved, the merged `MarkdownStyleSheet` is passed into `MarkdownBuilder`, which consumes its dual representation to style the widget tree. During inline element traversal (`visitElementBefore`), `MarkdownBuilder` retrieves the tag's base style via `styleSheet.styles[tag]` and cascades it with the parent inline element's style using `parentStyle != null ? parentStyle.merge(tagStyle) : tagStyle`. This allows nested inline formatting (for example, bold text inside an italic link) to inherit and overlay styles hierarchically. Simultaneously, `MarkdownBuilder` reads non-text properties directly from named fields to govern block-level structure: inserting vertical `SizedBox(height: styleSheet.blockSpacing)` separators between blocks, wrapping text blocks in `Padding` using `pPadding` and `h1Padding`–`h6Padding`, aligning block content via `_wrapAlignmentForBlockTag`, configuring `Table` widgets via `tableColumnWidth` and `tableBorder`, and constructing a `StrutStyle` in `_buildRichText` from `styleSheet.p` fallbacks so that mixed font weights within a paragraph do not cause vertical line-height jitter.

Sources: [builder.dart](lib/src/builder.dart#L295-L297), [builder.dart](lib/src/builder.dart#L404-L478), [builder.dart](lib/src/builder.dart#L720-L738), [builder.dart](lib/src/builder.dart#L879-L929), [builder.dart](lib/src/builder.dart#L974-L1012)

## Practical Patterns and Verification

In application code, the idiomatic construction pattern is to chain a theme factory with `copyWith` (as demonstrated in `wrap_alignment_demo.dart`) or to merge a sparse override sheet onto a theme base (as tested in `text_test.dart`). Because `TextStyle` fields merge compositionally while padding, decoration, and alignment fields replace wholesale, developers should specify complete `EdgeInsets` or `BoxDecoration` objects when overriding structural styles, and partial `TextStyle` objects when adjusting individual typographic attributes.

Sources: [wrap_alignment_demo.dart](example/lib/demos/wrap_alignment_demo.dart#L106-L132), [text_test.dart](test/text_test.dart#L279-L310), [style_sheet_test.dart](test/style_sheet_test.dart#L221-L280)

To continue exploring the styling subsystem, see [Theme Family Detection across material_ui and SDK Themes](9-theme-family-detection-across-material_ui-and-sdk-themes) for how ancestor widget inspection selects the base theme family. To see how the resolved style sheet drives recursive widget generation, proceed to [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction) and [Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics). For extending the renderer with custom tag styles and padding builders, consult [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders).