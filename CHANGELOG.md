## 8.0.0-dev.82 - 2027-01-02

- Lockstep 8.0.0-dev.82 release: `zorphy`/`zorphy_annotation ^5.0.1`, `zuraffa_core ^8.0.0-dev.82`, `zuraffa_ci ^1.5.16`, `zuraffa_mutation_gate ^0.20.7`, `zuraffa_mutation_test ^2.0.13`, Dart `^3.14.0`.

## 8.0.0-dev.72 - 2026-12-30

Release 8.0.0-dev.72: core/codegen 8.0.0-dev.72, zorphy 3.11.8, zuraffa_ci 1.5.13, mutation_test 2.0.11, mutation_gate 0.20.2

## 8.0.0-dev.70 - 2026-12-28

Mono-version alignment to 8.0.0-dev.70 (zuraffa_core ^8.0.0-dev.70, zorphy 3.11.7, zuraffa_ci 1.5.12, mutation_gate 0.20.1, mutation_test 2.0.9).

## 8.0.0-dev.66 - 2026-12-25

8.0.0-dev.66 train line (core/codegen/zuraffa/flutter dev.66), zorphy 3.11.4, mutation_gate 0.19.0, mutation_test 2.0.7, zuraffa_ci 1.5.8.

## 8.0.0-dev.63 - 2026-12-23

dev.63 release: zorphy 3.11.2, zuraffa_ci 1.5.7, mutation_test 2.0.5, mutation_gate 0.18.7

## 8.0.0-dev.61 - 2026-12-23

dev.61 release: zorphy 3.11.1, zuraffa_ci 1.5.5, mutation_test 2.0.4, mutation_gate 0.18.6

## 8.0.0-dev.60 - 2026-12-22

dev.60 release: zorphy 3.11.0, zuraffa_ci 1.5.4, mutation_test 2.0.3, mutation_gate 0.18.5

## 8.0.0-dev.58 - 2026-12-21

### Changed
- Mono-version alignment to 8.0.0-dev.58: fleet deps and mutation toolchain floors move together.

## 8.0.0-dev.1 - 2026-12-15

* **Added: Zuraffa v8 UI integration** (#138). The package now depends on `zuraffa_ui` and resolves its default style sheet from the v8 semantic token set: `MarkdownStyleSheet.fromZfaTokens` maps a `ZfaThemeTokens` (colors, typography, spacing) onto every Markdown element, `zfaThemeTokensOf` reads the ambient `ZfaThemeScope` or derives tokens from a `ZfaTheme`, and the theme fallback prefers them over the `material_ui`/SDK resolution. An application on the v8 stack therefore renders Markdown with the same tokens as the rest of its UI.
* **Added: SDUI Markdown slot** (#138). `registerZfaMarkdownSlots` registers the `zuraffa.markdown` slot on a `ZfaWidgetRegistry`; a `SlotUiNode` carrying a `data` param renders through `ZfaMarkdownSlot` (with an optional `selectable` param), so a server-driven screen can compose Markdown without a new AST node type.
* **Added: release and API metadata** (#138). `PUBLISH.md` documents the tag-triggered publish flow and the mono-version policy; `api.txt` is the public API golden, checked by `scripts/api_snapshot.dart --check`; `mutation-scope.xml` plus `scripts/mutation_gate.sh` wire the fleet's 100% mutation gate over `lib/src/`.
* **Changed: CI hardening** (#138). Both workflows now declare least-privilege `permissions:` and pin every action to a commit SHA; the mutation sweep runs sharded on trunk pushes and manual runs, the API snapshot check runs with validation, and the push trigger names the actual default branch (`master`).
* **Changed: aligned with the v8 fleet line** - version `8.0.0-dev.1`, `zuraffa_ui ^8.0.0-dev.40`.

## Unreleased

* **Fixed: table body cells follow the ambient text direction** (#27). A `td` with no `align` attribute used a physical `TextAlign.left`, so in a right-to-left subtree its text stayed on the left while every other block moved to the right. Body cells now default to `TextAlign.start`, and an explicit `align="left"`/`align="right"` keeps its physical side (the cell's `Wrap` alignment is mirrored under RTL to match). `test/rtl_test.dart` covers headings, lists, task lists, blockquotes, code blocks and tables under `Directionality.rtl`, and the README documents RTL usage.
* **Fixed: `selectable: true` no longer partitions an ancestor `SelectionArea`** (#39). The widget always built its own `SelectableRegion`, so wrapping selectable Markdown in a `SelectionArea` produced two nested selection surfaces: the inner one took every pointer event, the outer one's `onSelectionChanged` never saw the Markdown, and a selection could not extend across its boundary. When an enabled `SelectionContainer` already exists above the widget, the Markdown now joins that surface (rendering plain `Text.rich` and registering its block-joining delegate) instead of nesting a second region. `onSelectionChanged` on the Markdown is only called when the widget owns the surface, so listen on the ancestor area in that case. Covered by `test/selection_area_compatibility_test.dart`.

* **Added: `maxLines` and `overflow` on `Markdown` and `MarkdownBody`** (#64). Both are forwarded to every rendered text block (paragraph, header, list item, table cell, ...) rather than to the document as a whole, since Flutter has no widget that clips an arbitrary tree by line count. The per-block `SelectableText` path forwards `maxLines` only, because `SelectableText` has no `overflow` parameter. Changing either parameter re-parses the Markdown, so a live rebuild applies the new values.
* **Changed: blockquotes render as an indented block instead of a filled box** (#68). The default `blockquoteDecoration` is now only a left rule — no background fill, no rounded corners — and `blockquotePadding` indents the content from that rule on the left instead of padding it on every side. The previous boxed look is one `copyWith` away: pass a `blockquoteDecoration` with a `color` and `borderRadius` and a symmetric `blockquotePadding`.
* **Added: `MarkdownElementBuilder.visitElementAfterWithContextAndChild`** (#47). A non-breaking hook that receives the widget built for an element's children, so a custom block builder can wrap the Markdown rendered inside the block instead of discarding it. The default implementation delegates to `visitElementAfterWithContext`, so existing builders are unaffected.
* **Fixed: reconfiguring the syntax set now re-parses the Markdown** (#69). `MarkdownWidget.didUpdateWidget` compared the data, style sheet and a few rendering flags but not the parser configuration, so swapping `extensionSet`, `blockSyntaxes` or `inlineSyntaxes` on a live widget kept rendering with the old grammar (the example app worked around it with a widget `Key`). All three are now compared too, so the configured syntax set actually takes effect. `test/syntax_configuration_test.dart` covers the three swaps and pins that parsing never mutates a supplied or static `ExtensionSet` (the side effect reported upstream for `TaskListSyntax`, which this fork no longer injects).
* **Added: video embedding through a `videoBuilder` hook** (#32). `Markdown`, `MarkdownBody` and `MarkdownWidget` take a `MarkdownVideoBuilder` that is called for a link or image whose target ends with one of `MarkdownBuilder.videoExtensions` instead of rendering it as a link or image; the package still ships no video player, the callback supplies one. A video image keeps its `#…` media fragment, a video link is not wired to `onTapLink`, and nested media builds the video widget once.


## 7.6.2

* **Added: in-page anchor links** (#80). A link to a heading in the same document (`[Contents](#contents)`) now scrolls that heading into view instead of being handed to `onTapLink` as an external URL. Every `h1`–`h6` gets a GitHub-style id from its plain text (`## Developer Tools` becomes `developer-tools`, repeated headings are suffixed `-1`, `-2`, …); a fragment may be written exactly, percent-encoded, or like the heading text. `Markdown`'s lazily built list is searched until the target is built, and `MarkdownBody` scrolls its enclosing scroll view. `MarkdownWidget.anchorLinks` (default `true`) opts out.

* **Added: per-element block spacing** (#81). `MarkdownStyleSheet.blockSpacingByTag` gives one block element (a heading, a list item, a code block, ...) its own margin instead of the single `blockSpacing`: the gap between two adjacent blocks is the larger of their two effective spacings, and a tag missing from the map keeps `blockSpacing` (or `listSpacing` inside a list).
* **Added an opt-in `relaxedEmphasis` for strong runs closed by an attached suffix** (#86). In Korean and Japanese text a particle is often glued to the closing `**` (`**"책 5권"**처럼`); CommonMark then does not treat the closer as right-flanking and leaves both markers literal. `Markdown`, `MarkdownBody` and `MarkdownWidget` now take `relaxedEmphasis` (default `false`); when enabled, a `**` run whose opener can open, whose content ends in punctuation and whose closer is followed by an attached suffix is closed anyway, keeping the suffix as normal text. Changing the parameter re-parses the Markdown.

* **Fixed: a paragraph followed by a lone hyphen is no longer swallowed by an empty bullet** (#17). Text ending in a break line and a `-` line rendered as just `•`, dropping everything before it: `markdown` 7.3.1 parsed the hyphen as an empty list item instead of a setext heading underline. The dependency is now `markdown` `^7.4.0`, which keeps the paragraph text (matching GitHub's rendering) and is covered by a regression test in `test/list_test.dart`.
* **Added a `forceStrutHeight` opt-out for the forced line height** (#89). Every text block was laid out with a forced `StrutStyle`, which clips lines when a block mixes font sizes or uses custom fonts. `Markdown`, `MarkdownBody`, `MarkdownWidget` and `MarkdownBuilder` now take `forceStrutHeight` (default `true`); set it to `false` and the strut still applies as a minimum line height while lines grow to their natural height. Blocks containing an inline `WidgetSpan` remain exempt from forcing. Changing the parameter re-parses the Markdown.
* **Fixed: an image source that is not an image no longer disappears** (#52). `MarkdownBody` built an `Image` for every `![alt](src)` and, when the source was not decodable as an image (the reported case was an SVG document served over HTTP), the decode error was swallowed by an empty error widget. The image error now renders the alt text instead, for network, asset, file and `data:` image sources; a source with no usable scheme (e.g. `mailto:`) renders its alt text too instead of being dropped.
* **Fixed: the README's migration guide named the wrong source package.** The
  "Migrating from" section and both of its diffs read `zuraffa_markdown` on both
  sides, so they told upgraders to migrate from the package they were moving *to*.
  The source is `flutter_markdown_plus` 1.0.12. This corrects the text that shipped
  in 7.6.1's pub.dev listing (review finding on #1).
* **Fixed: an application on the SDK's `MaterialApp` now keeps its own theme** (review finding on #1). `kFallbackStyle` read `material_ui`'s `Theme.of(context)` unconditionally, but that only resolves a `material_ui` ancestor — under an SDK `MaterialApp` it silently returned `material_ui`'s built-in fallback theme, so the app's colours and typography were dropped from rendered Markdown without any error. Both fallbacks now pick the family from the tree: `MarkdownStyleSheet.fromSdkTheme` / `fromSdkCupertinoTheme` read the SDK theme when an SDK `Theme`/`CupertinoTheme` ancestor is present, otherwise the `material_ui`/`cupertino_ui` one. Both theme families now work in the same package, and both are covered by `test/theme_family_test.dart`.
* **Added: a custom image error builder** (#16). `MarkdownWidget.imageErrorBuilder` lets a caller supply its own error widget for an image that fails to load or decode, instead of the default alt-text fallback (or empty box). It applies only when `imageBuilder` is null, since a custom image builder owns its own error handling.

## 7.6.1

* **Fork of `flutter_markdown_plus` 1.0.12**, published as part of the Zuraffa fleet and aligned with the rest of the fleet at version 7.6.1 (`zuraffa`, `zuraffa_ui`, `zuraffa_graphql`). The package is renamed to `zuraffa_markdown`; the public API is otherwise unchanged.
* **Fixed: rendering inside an application built on `material_ui`** (upstream issue [#144](https://github.com/foresightmobile/flutter_markdown_plus/issues/144), [#151](https://github.com/foresightmobile/flutter_markdown_plus/issues/151)). `lib/src/style_sheet.dart`, `widget.dart`, `builder.dart`, `_functions_io.dart` and `_functions_web.dart` now read the `material_ui` / `cupertino_ui` theme families instead of the SDK's bundled Material library. Previously the fallback style generator called `Theme.of(context)` unconditionally, so a `material_ui` tree — which has no SDK `Theme` ancestor — could not render at all, and passing a complete `styleSheet` did not help because the fallback was computed before the caller's sheet was merged over it.
* The theme family is resolved from the build context, so an application can mix families: a `material_ui` subtree resolves the fork family, an SDK `MaterialApp` subtree keeps resolving the SDK family unchanged.
* **Raised the SDK floor to Flutter 3.47.0 / Dart 3.13.0**, required by `material_ui`. Flutter 3.47 deprecated `package:flutter/material.dart` in favour of `material_ui`, so this is the direction the ecosystem is moving.
* Added `material_ui` and `cupertino_ui` dependencies.

## 1.0.12

* Added golden render regression tests for the Markdown widgets, covering text formatting, emphasis, blockquotes, lists, tables, task lists, and code blocks. They render with real fonts and run in the local `flutter test` suite; like the existing image goldens they are platform-specific, and are skipped on CI (whose Flutter `stable` channel is unpinned) to avoid flaky pixel-exact diffs when the toolchain drifts

## 1.0.11

* Overhauled the README: added a feature list, installation instructions, a widget comparison (`Markdown` / `MarkdownBody` / `MarkdownRaw`), and code examples for link handling (`onTapLink`), `MarkdownStyleSheet` styling, and custom element builders — documenting the previously undocumented `onTapLink` and `styleSheet` APIs (resolves #123)
* Added screenshots to the pub.dev listing showcasing rich-text formatting, GitHub Flavored Markdown tables and task lists, and code blocks
* Pointed the `documentation` link at the generated API docs on pub.dev

## 1.0.10

* Added a `contextMenuBuilder` parameter to `Markdown` and `MarkdownBody`, letting callers customise or suppress (pass `null`) the text-selection toolbar shown when `selectable` is enabled. Defaults to the platform-adaptive Flutter selection toolbar, so existing behaviour is unchanged (#134)
* `onSelectionChanged` now reports the full selectable plain text via `TextSpan.toPlainText()`. Previously, paragraphs containing rich/nested inline spans (bold, italic, code, links) reported the top-level `TextSpan.text`, which was `null` for multi-child spans; callers now receive the complete text so `TextSelection.textInside` works as expected (#134)

**Thanks to our contributors:**
* [@momadvisor](https://github.com/momadvisor) for the `contextMenuBuilder` parameter and plain-text selection fix (#134)

## 1.0.9

* Fixed custom inline `builders` (e.g. `a`) duplicating trailing text when the element had multiple children, such as link text containing a `_` or `*` delimiter that the parser splits into separate text nodes (#132)

**Thanks to our contributors:**
* [@Jess-Gabia](https://github.com/Jess-Gabia) for reporting the issue and identifying the fix (#132)
* [@amungi](https://github.com/amungi) for confirming the fix in production

## 1.0.8

* Fixed custom `builders` and `paddingBuilders` for the `hr` tag being ignored
* Fixed bold, italic, and link formatting not rendering inside blockquotes
* Forced a consistent line height within each text block so mixed font weights (e.g. bold) no longer shift line height, while headers and other blocks keep their own height
* Updated the default blockquote styling to be theme-aware (uses `surfaceContainerHighest` with a primary-coloured left border) for better light/dark mode support
* Added a `noScroll` option to the `Markdown` widget to render content in a non-scrolling `Column` for use inside an existing scroll view
* Added an integration test suite (`example/integration_test/`) that runs on a device or emulator, covering link taps, scrolling, task-list checkboxes, text selection, and example app launch
* Added `scripts/integration_test.sh` and a GitHub Actions job that runs the integration tests on an Android emulator
* Migrated linting to `package:flutter_lints`, retaining strict type analysis and required public API documentation
* Updated dependencies: `markdown` to `^7.3.1`, `mockito` to `^5.7.0`, and pinned `leak_tracker_flutter_testing`
* Aligned the example app's Flutter constraint with the package and added a `documentation` link to the pubspec
* Updated the example app's Android Gradle Plugin to 8.6.0 (Flutter's current minimum) and removed an unused Google Cloud Artifact Registry Gradle plugin
* Excluded the locally symlinked `flutter_markdown_plus_latex` package from analysis and publishing

**Thanks to our contributors:**
* [@joelbrostrom](https://github.com/joelbrostrom) for fixing custom builders on the `hr` tag (#131)
* [@vsaase](https://github.com/vsaase) for fixing inline formatting inside blockquotes (#128)
* [@domhel](https://github.com/domhel) for theme-aware blockquote styling (#42)
* [@szuwest](https://github.com/szuwest) for the strong text line-height fix (#130)
* [@senlinjun](https://github.com/senlinjun) for the `noScroll` option (#38)

## 1.0.7

* Improved pub.dev score by making example app source code available in published package
* Updated `.pubignore` to only exclude build artifacts and generated files instead of entire example directory
* Fixed linter warnings by removing unnecessary null default values in `MarkdownStyleSheet`
* Added `CLAUDE.md` documentation for AI-assisted development
* Enhanced README with package history and link to LaTeX support package
* Standardized formatter configuration across project

## 1.0.6

* Fix cursor behavior when using custom builder for anchor tags. The code now only manages `_linkHandlers` when there is no custom builder for anchor tags, preventing conflicts between the default link recognizer and custom builder widgets.
* New properties introduced to `MarkdownStyleSheet`: `tableHeadCellsPadding` and `tableHeadCelssDecoration`.
* Implemented automatic table content clipping to respect rounded borders when `tableBorder` specifies a border radius.

**Thanks to our contributors:**
* [@mark-nicepants](https://github.com/mark-nicepants) for fixing null pointer issues with custom builders
* [@jlandon](https://github.com/jlandon) for adding table header cell customization features
* [@4rthurmonteiro](https://github.com/4rthurmonteiro) for the link builder fix

## 1.0.5

* Minor dependency updates to help with builds

## 1.0.4

* Ignore example directory to resolve publishing issues and reduce package size

## 1.0.3

* Add support for LaTeX rendering in markdown.

## 1.0.2

* Updating check scripts

## 1.0.1+1

* Adds support for `blockquote` for `Markdown` widget.

## 1.0.0+1

* Initial commit of the flutter_markdown_plus plugin as published on https://pub.dev/packages/flutter_markdown_plus

## 0.7.6+2

* Updates README to indicate that this package will be discontinued.

## 0.7.6+1

* Adds horizontal scrolling for table when using `tableColumnWidth: IntrinsicColumnWidth()`.

## 0.7.6

* Adds styleSheet option `tableScrollbarThumbVisibility` for setting the `thumbVisibility` on tables' `ScrollBar`.

## 0.7.5

* Makes table column custom alignment work even when text wraps.
* Updates minimum supported SDK version to Flutter 3.22/Dart 3.4.
* Fixes some memory leaks.

## 0.7.4+3

* Passes a default error builder to image widgets.

## 0.7.4+2

* Fixes pub.dev detection of WebAssembly support.

## 0.7.4+1

* Makes it so that custom blocks are not limited to being a Column or
  SizedBox.

## 0.7.4

* Makes paragraphs in blockquotes soft-wrap like a normal `<blockquote>` instead of hard-wrapping like a `<pre>` block.

## 0.7.3+2

* Resolves an issue where code blocks in markdown were not highlighted during selection.

## 0.7.3+1

* Fixes issue with table column alignments not being respected.
* Updates minimum supported SDK version to Flutter 3.19/Dart 3.3.

## 0.7.3

* Adds horizontal scrolling for table when using `tableColumnWidth: FixedColumnWidth(width)`.

## 0.7.2+1

* Fixes a crash caused by text selection when `selectable` is true and `onSelectionChanged` is null.

## 0.7.2

* Multiple code blocks within a single markdown will now use separate ScrollControllers.

## 0.7.1

* Allows for choosing a custom font feature to create superscript in footnotes when the font does not support the `supr`
  font feature.
    * Use the `superscriptFontFeatureTag` property in `MarkdownStyleSheet`.
    * For example, for the `Roboto` font which doesn't support `supr`, you can set `numr`.

## 0.7.0

* **BREAKING CHANGES**:
    * Replaces parameters at `bulletBuilder` with `MarkdownBulletParameters`.
    * Introduces a new parameter `nestLevel` that exposes the bullet item's nesting level.

## 0.6.23

* Gracefully handle image dimension parsing failures.

## 0.6.22+1

* Removes `_ambiguate` methods from code.

## 0.6.22

* Introduces a new `MarkdownElementBuilder.isBlockElement()` method to specify if custom element
  is a block.

## 0.6.21+1

* Adds `onSelectionChanged` to the constructors of `Markdown` and `MarkdownBody`.

## 0.6.21

* Fixes support for `WidgetSpan` in `Text.rich` elements inside `MarkdownElementBuilder`.

## 0.6.20+1

* Updates minimum supported SDK version to Flutter 3.19.

## 0.6.20

* Adds `textScaler` to `MarkdownStyleSheet`, and deprecates `textScaleFactor`.
    * Clients using `textScaleFactor: someFactor` should replace it with
      `TextScaler.linear(someFactor)` to preserve behavior.
* Removes use of deprecated Flutter framework `textScaleFactor` methods.
* Updates minimum supported SDK version to Flutter 3.16.

## 0.6.19

* Replaces `RichText` with `Text.rich` so the widget can work with `SelectionArea` when `selectable` is set to false.

## 0.6.18+3

* Updates minimum supported SDK version to Flutter 3.10/Dart 3.0.
* Fixes lint warnings.

## 0.6.18+2

* Removes leading whitespace from list items.

## 0.6.18+1

* Fixes a typo in README.

## 0.6.18

* Adds support for `footnote`.

## 0.6.17+4

* Fixes an issue where a code block would overlap its container decoration.

## 0.6.17+3

* Fixes an incorrect note about SDK versions in the 0.6.17+2 CHANGELOG.md entry.

## 0.6.17+2

* Adds pub topics to package metadata.

## 0.6.17+1

* Deletes deprecated splash screen meta-data element.
* Updates README to improve examples of using Markdown.

## 0.6.17

* Introduces a new `MarkdownElementBuilder.visitElementAfterWithContext()` method passing the widget `BuildContext` and
  the parent text's `TextStyle`.

## 0.6.16

* Adds `tableVerticalAlignment` property to allow aligning table cells vertically.

## 0.6.15+1

* Fixes 'The Scrollbar's ScrollController has no ScrollPosition attached' exception when scrolling scrollable code
  blocks.
* Fixes stale ignore: prefer_const_constructors.
* Updates minimum supported SDK version to Flutter 3.10/Dart 3.0.

## 0.6.15

* Fixes unawaited_futures violations.
* Updates minimum Flutter version to 3.3.
* Aligns Dart and Flutter SDK constraints.
* Replace `describeEnum` with the `name` getter.
* Supports custom rendering of tags without children.

## 0.6.14

* Require `markdown: ^7.0.0`

## 0.6.13+1

* Adjusts code to account for nullability change in Flutter SDK.
* Updates the example to specify the import for `DropdownMenu`.

## 0.6.13

* Support changes in the latest `package:markdown`.

## 0.6.12

* Markdown Lists now take into account `fitContent` instead of always expanding to the maximum
  horizontally ([flutter/flutter#108976](https://github.com/flutter/flutter/issues/108976)).

## 0.6.11

* Deprecates and removes use of `TaskListSyntax` as new markdown package supports checkboxes natively.
  Consider using `OrderedListWithCheckBoxSyntax` or `UnorderedListWithCheckBoxSyntax` as a replacement.
* Changes `_buildCheckbox()` to inspect state of checkbox input element by existence of `'checked'` attribute.

## 0.6.10+6

* Removes print logged when not handling hr for alignment.
* Removes print logged when not handling li for alignment.

## 0.6.10+5

* Fixes lint warnings.

## 0.6.10+4

* Updates text theme parameters to avoid deprecation issues.

## 0.6.10+3

* Fixes shrinkWrap not taken into account with single
  child ([flutter/flutter#105299](https://github.com/flutter/flutter/issues/105299)).

## 0.6.10+2

* Migrates from `ui.hash*` to `Object.hash*`.

## 0.6.10+1

* Updates Linux example to remove unneeded library dependencies that
  could cause build failures.
* Updates for non-nullable bindings.

## 0.6.10

* Update `markdown` dependency

## 0.6.9+1

* Remove build status badge from `README.md`

## 0.6.9

* Leading spaces in a paragraph and in list items are now ignored according
  to [GFM #192](https://github.github.com/gfm/#example-192) and [GFM #236](https://github.github.com/gfm/#example-236).

## 0.6.8

* Added option paddingBuilders

## 0.6.7

* Fix `unnecessary_import` lint errors.
* Added option pPadding
* Added options h1Padding - h6Padding

## 0.6.6

* Soft line break

## 0.6.5

* Fix unique Keys for RichText blocks

## 0.6.4

* Fix merging of spans when first span is not a TextSpan

## 0.6.3

* Fixed `onTap`, now the changed hyperlinks are reflected even with keeping the same link name unchanged.

## 0.6.2

* Updated metadata for new source location
* Style changes to conform to flutter/packages analyzer settings

## 0.6.1

* Added builder option bulletBuilder

## 0.6.0

* Null safety release
* Added stylesheet option listBulletPadding
* Fixed blockquote inline styling
* Added onTapText handler for selectable text

## 0.6.0-nullsafety.2

* Dependencies updated for null safety

## 0.6.0-nullsafety.1

* Fix null safety on web
* Image test mocks fixed for null safety

## 0.6.0-nullsafety.0

* Initial null safety migration.

## 0.5.2

* Added `MarkdownListItemCrossAxisAlignment` to allow for intrinsic height
  measurements of lists.

## 0.5.1

* Fix user defined builders

## 0.5.0

* BREAKING CHANGE: `MarkdownTapLinkCallback` now has three parameters, not one, exposing more
  information about a tapped link.
    * Note for upgraders, the old single parameter `href` is now the second parameter to match the specification.
* Android example upgraded
* Test coverage updated to match GitHub Flavoured Markdown and CommonMark
* Handle links with empty descriptions
* Handle empty rows in tables

## 0.4.4

* Fix handling of newline character in blockquote
* Add new example demo
* Use the start attribute in ordered list to set the first number
* Revert changes made in PR #235 (which broke newline handling)

## 0.4.3

* Fix merging of `MarkdownStyleSheets`
* Fix `MarkdownStyleSheet` textScaleFactor to use default value of 1.0, if not provided, instead using the
  textScaleFactor of the nearest MediaQuery

## 0.4.2

* Fix parsing of image caption & alt attributes
* Fix baseline alignment in lists
* Support `LineBreakSyntax`

## 0.4.1

* Downgrade Flutter minimum from 1.17.1 to 1.17.0 for Pub

## 0.4.0

* Updated for Flutter 1.17
* Ignore newlines in paragraphs
* Improve handling of horizontal rules

## 0.3.5

* Fix hardcoded colors and improve Darktheme
* Fix text alignment when formatting is involved

## 0.3.4

* Add support for text paragraphs and blockquotes.

## 0.3.3

* Add the ability to control the scroll position of the `MarkdownWidget`.

## 0.3.2

* Uplift `package:markdown` dependency version to enable deleting HTML unescape URI workaround
* Explictly state that Flutter 1.10.7 is the minimum supported Flutter version in the library `pubspec.yaml`.

## 0.3.1

* Expose `tableColumnWidth`
* Add `MarkdownStyleSheet.fromCupertinoTheme`
* Fix `MarkdownStyleSheet.blockquote`
* Flutter for web support
* Add physic and shrinkWrap to Markdown widget
* Add MarkdownBody.fitContent
* Support select text to copy
* Fix list bullet alignment
* HTML unescape URIs (temporary workaround
  for [dart-lang/markdown #272](https://github.com/dart-lang/markdown/issues/272))
* Rebuilt `example/android` and `example/ios` directories

**Note:** this version has an implicit minimum supported version of Flutter 1.10.7.
See [flutter/flutter_markdown issue #156](https://github.com/flutter/flutter_markdown/issues/156) for more detail.

## 0.3.0

* Support GitHub flavoured Markdown
* Support strikethrough
* Convert TextSpan to use new InlineSpan API

## 0.2.0

* Updated environment sdk constraints to make the package
  Dart 2 compatible. As a result, usage of this version and higher
  requires a Dart 2 SDK.

## 0.1.6

* Updated `markdown` dependency.

## 0.1.5

* Add `mockito` as a dev dependency. Eliminate use of `package:http`, which
  is no longer part of Flutter.

## 0.1.4

* Add `li` style to bullets

## 0.1.3

* Add `path` and `http` as declared dependencies in `pubspec.yaml`

## 0.1.2

* Add support for horizontal rules.
* Fix the `onTap` callback on images nested in hyperlinks

## 0.1.1

* Add support for local file paths in image links. Make sure to set the
  `imageDirectory` property to specify the base directory containing the image
  files.

## 0.1.0

* Roll the dependency on `markdown` to 1.0.0
* Add a test and example for image links
* Fix the `onTap` callback on hyperlinks

## 0.0.9

* First published version
