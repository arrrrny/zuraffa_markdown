# zuraffa_markdown Audit Report — full repository @ b8b2765bc209fe8db76507a9b6ad220e616dbb37

Audited 125 inventoried files (27,456 LOC across `lib/`, `test/`, `example/lib/`, `example/test/`, `scripts/`, `.github/`; `lib/`: 28 files, 5,669 LOC; `test/`: 63 `.dart` files).
Inventory command: `find lib test example/lib example/test scripts .github -type f \( -name '*.dart' -o -name '*.sh' -o -name '*.yml' -o -name '*.yaml' \) | sort | tee files.txt | xargs wc -l | tail -n 1` → `27456 total` (`125` files).
Read status: 28/28 `lib/` files read whole; 9/9 `scripts/` files read whole; 2/2 `.github/workflows/` files read whole; 21/21 `example/lib/` files read whole; 2/2 `example/test/` files read whole; 2/2 `example/integration_test/` files read whole; 61/63 `test/` Dart files read whole (`test/emphasis_test.dart` lines 1–800 read + tail grepped for skips; `test/link_test.dart` lines 1–800 read + tail grepped for skips).

Verified against resolved pins (`.dart_tool/package_config.json`, `flutter pub get --enforce-lockfile`, Flutter 3.50.1 / Dart 3.14.0):
- `markdown@7.4.0`
- `material_ui@1.14.0`
- `cupertino_ui@1.1.8`
- `zuraffa_ui@8.0.0-dev.70`
- `zuraffa_core@8.0.0-dev.70`
- `meta@1.19.0`, `path@1.9.1`, `analyzer@14.8.0`, `api_summary@1.3.1`, `flutter_lints@6.0.0`, `leak_tracker_flutter_testing@3.0.10`, `mockito@5.9.1`, `build@5.0.0`, `standard_message_codec@0.0.1+5`, `zorphy_annotation@3.11.7`, `zuraffa_ci@1.5.8`, `zuraffa_mutation_gate@0.19.0`, `zuraffa_mutation_test@2.0.7`.

Excluded open issues (Phase-0 snapshot `2026-12-30T06:22:35Z`, re-listed `2026-12-30T06:32:29Z`, identical 4 open issues): `#160`, `#168`, `#181`, `#183`.
Open PRs: `#177` (`fix: #168 — accept pre-existing master failures ...`).
Repo rules read: `AGENTS.md`, `~/.agents/AGENTS.md`, `.specify/memory/constitution.md` (unpopulated template), `CONTRIBUTING.md`, `PUBLISH.md`, `analysis_options.yaml`, `coverage-floor.txt`, `mutation-scope.xml`.

## 1. Architectural strengths & design weaknesses (SWOT input)

### Strengths
- **Dual theme-family discrimination is contract-verified**: `material_ui@1.14.0/lib/src/theme.dart` (`Theme.of` returns `ThemeData.fallback()`) and `cupertino_ui@1.1.8/lib/src/theme.dart` (`CupertinoTheme.of` returns `const CupertinoThemeData()`) confirm why null checks cannot distinguish SDK vs `material_ui`/`cupertino_ui` themes; `lib/src/_functions_io.dart:100-113` and `lib/src/_functions_web.dart:103-116` use exact ancestor widget types, proven by `test/theme_family_test.dart`.
- **v8 dynamic-UI & theme-token contracts match `zuraffa_ui@8.0.0-dev.70` exactly**: every token key read in `lib/src/style_sheet/sheet_builders.dart` (`text.body`, `text.headlineLarge`, `text.title`, `text.subtitle`, `text.section`, `text.blockquote`, `text.table`, `text.list`, `accent.primary`, `surface.muted`, `border.default`) matches `ZfaThemeTokens.fromThemeData` in `zuraffa_ui-8.0.0-dev.70/lib/src/ast/ui_theme_tokens.dart:83-136`, and `ZuraffaApp`/`ZfaTheme`/`ZfaThemeData` exist in `zuraffa_ui-8.0.0-dev.70/lib/zuraffa_ui.dart`.
- **All 28 `lib/` files are under the 600-LOC ceiling** (max: `lib/src/style_sheet.dart` at 545 LOC; `builder.dart` 295 LOC; `widget.dart` 28 LOC), decomposed cleanly via `part`/`part of` with `api.txt` current and all `lib/src/` files except `_functions_web.dart` registered in `mutation-scope.xml` and `mutation-weights.txt`.
- **Local static and test gates pass cleanly on HEAD `b8b2765`**: `flutter analyze --fatal-infos --no-pub .`, `flutter analyze --fatal-infos --no-pub example`, `sh ./scripts/format.sh --set-exit-if-changed`, `dart run scripts/api_snapshot.dart --check`, `flutter test --concurrency=2 --no-pub` (`+795 ~5`), and `cd example && flutter test --concurrency=2 --no-pub` (`+11`).
- **Leak tracking is enabled globally** via `test/flutter_test_config.dart:10` (`LeakTesting.enable()`).
- **Strong fail-closed coverage-floor gate logic**: `scripts/coverage_floor.dart` fails closed on missing lcov, `total == 0`, unusable floor, or below-floor truncated hundredths, with unit tests in `test/coverage_floor_gate_test.dart`.
- **Ordered-list/anchor/blank-line edge cases already hardened**: `_registerAnchor` avoids collisions even when `## Foo`, `## Foo-1`, `## Foo` coexist (`build_ops.dart:72-81`); `listPattern` in `markdown@7.4.0` caps digits to `\d{1,9}`; `Document.parseLines` guards reference expansion and `BlockParser` caps recursion depth at 128; `ZfaMarkdownSlot` reads params safely via `ZfaSlotParams` (`stringParam`, `boolParam`).
- **Test-suite registration guard**: `test/all.dart:83-99` enforces that every VM `*_test.dart` file is registered in the aggregated suite the mutation sweep runs.

### Design weaknesses
- **Shared mutable global state in `MarkdownBuilder`**: `_kBlockTags` is a library-level mutable `List<String>` mutated on every `build()` call (G1).
- **Hand-maintained 60-field value class drift in `MarkdownStyleSheet`**: `copyWith`, `_equals`, `_hashCode`, and `_mergeImpl` are manually synchronized across ~60 fields, already causing silent drops (`tableScrollbarThumbVisibility`), an `==`/`hashCode` contract violation (`textScaleFactor`), and null-check crashes on sparse sheets (G2, G15).
- **Incomplete rebuild invalidation contract**: `_MarkdownWidgetState.didUpdateWidget` manually enumerates a subset of `MarkdownWidget` fields and omits 16 inputs that `_parseMarkdown()` / `MarkdownBuilder` consume (G3).
- **Asymmetric IO vs Web platform implementations with unguarded parsing**: `_functions_io.dart` and `_functions_web.dart` duplicate image/data URI handling with diverging join semantics and missing `try/catch` guards (G4, G5).
- **Force-unwraps (`!`) and unsafe casts (`as`) on public API and AST boundaries**: `MarkdownBuilder` assumes non-null `MarkdownStyleSheet` fields, `TapGestureRecognizer`, non-null `img['src']`, non-null `li.children`, valid `ol['start']`, non-empty `sup`, and single nested table (G7, G8, G9, G10, G16).
- **Test masks & skipped platform coverage**: `REQ-05` passes `String` regexes to `PatternSyntaxHighlighter`, `relaxed_emphasis_test.dart:173-180` asserts the `\\**` bug, `image_test.dart:113` is skipped on every platform (`!kIsWeb || !isLinux`), and `mutation-scope.xml` excludes `_functions_web.dart` (G14, G17, G23).
- **Uncertified CI history & release/doc drift**: 6 consecutive `cancelled` runs on `master` (HEAD `b8b2765` uncertified; all 13 prior completed runs in the top 20 failed; tracked in open `#181`), unguarded `publish.yaml`, drifted CI/example/`.fvmrc` pins, and stale `README.md`/`CONTRIBUTING.md`/`PUBLISH.md` docs (G18, G19, G20, G21, G22).

## 2. Verified, high-confidence NEW gaps

### G1. `MarkdownBuilder.build` mutates the global `_kBlockTags` list, leaking custom block tags across unrelated widgets and duplicating entries on every build — High
- **Location**: `lib/src/builder/elements.dart:3-22` (`_kBlockTags`); `lib/src/builder/build_ops.dart:25-29` (`_BuildOps.build`); `lib/src/builder/build_ops.dart:109` (`visitElementBefore`); `lib/src/builder/close_ops.dart:12` (`visitElementAfter`); `lib/src/builder/layout_ops.dart:72` (`_addAnonymousBlockIfNeeded`)
- **Defective code**:
  ```dart
  // lib/src/builder/elements.dart:3
  final List<String> _kBlockTags = <String>[ ... ];

  // lib/src/builder/build_ops.dart:25-29
  builders.forEach((String key, MarkdownElementBuilder value) {
    if (value.isBlockElement()) {
      _kBlockTags.add(key);
    }
  });
  ```
- **Concrete failure scenario**: Every widget that registers a custom block builder (e.g., `builders: {'em': MyBlockBuilder()}`) permanently appends `key` to the library-level `_kBlockTags` list with no deduplication and no per-instance scoping. On probe P16, rendering a second, unrelated `MarkdownBody(data: 'before *em* after')` with no builders split the single paragraph into three separate `RichText` blocks (`[before , em,  after]`). Repeated rebuilds also grow `_kBlockTags` without bound.
- **Mask**: `test/builder_test.dart:695-720` registers `'xsurvivor'` and never renders a second widget without that builder or inspects `_kBlockTags` isolation.
- **Single-PR fix**: Replace `_kBlockTags` mutation with an instance-level `Set<String> _instanceBlockTags` (or helper `bool _isBlockTag(String? tag) => _kBlockTags.contains(tag) || (builders[tag]?.isBlockElement() ?? false)`) and make `_kBlockTags` a `const Set<String>`. Add a regression test mirroring P16.
- **Filed as**: #187

### G2. `MarkdownStyleSheet.copyWith` drops `tableScrollbarThumbVisibility`, `operator ==` omits it, and `operator ==`/`hashCode` disagree on `textScaleFactor` — High
- **Location**: `lib/src/style_sheet/sheet_methods.dart:116` (`_copyWithImpl`); `lib/src/style_sheet/sheet_methods.dart:143-212` (`_equals`); `lib/src/style_sheet/sheet_methods.dart:214-281` (`_hashCode`); `lib/src/style_sheet/sheet_methods.dart:330` (`_mergeImpl`)
- **Defective code**:
  ```dart
  // sheet_methods.dart:116
  tableScrollbarThumbVisibility: tableScrollbarThumbVisibility,
  // sheet_methods.dart:188-190 (_equals omits tableScrollbarThumbVisibility and textScaleFactor)
  other.tableColumnWidth == s.tableColumnWidth &&
  other.tableMaxColumnWidth == s.tableMaxColumnWidth &&
  other.tableCellsPadding == s.tableCellsPadding &&
  // sheet_methods.dart:276-277 (_hashCode includes textScaleFactor, omits tableScrollbarThumbVisibility)
  s.textScaler,
  s.textScaleFactor,
  ```
- **Concrete failure scenario**:
  - Probe P1: `MarkdownStyleSheet(tableScrollbarThumbVisibility: true).copyWith(blockSpacing: 12).tableScrollbarThumbVisibility` returns `null` (100% of `copyWith` calls that omit the parameter, including `kFallbackStyle` and `_mergeImpl` — P4 returned `null`).
  - Probe P2 & P19c: `MarkdownStyleSheet(tableScrollbarThumbVisibility: true) == MarkdownStyleSheet(tableScrollbarThumbVisibility: false)` returns `true`, so updating `styleSheet` from `false` to `true` on `MarkdownBody` kept `Scrollbar.thumbVisibility == false`.
  - Probe P3: `MarkdownStyleSheet(textScaler: const TextScaler.linear(2.0)) == MarkdownStyleSheet(textScaleFactor: 2.0)` is `true`, while `hashCode` equality is `false` (`349468799` vs `262417486`), breaking `Set`/`Map` invariants.
- **Mask**: `test/table_test.dart:134-166` tests initial render only (never updates `tableScrollbarThumbVisibility` or chains `copyWith`/`merge`), and `test/style_sheet_test.dart` never asserts `==`/`hashCode` for `tableScrollbarThumbVisibility` or `textScaler` vs `textScaleFactor`.
- **Single-PR fix**: Change line 116 to `tableScrollbarThumbVisibility: tableScrollbarThumbVisibility ?? s.tableScrollbarThumbVisibility`, add `other.tableScrollbarThumbVisibility == s.tableScrollbarThumbVisibility` to `_equals` and `s.tableScrollbarThumbVisibility` to `_hashCode`, and remove `s.textScaleFactor` from `_hashCode` (since `_equals` compares the canonical `textScaler`). Add regression tests for P1–P4 and P19c.
- **Filed as**: #185

### G3. `_MarkdownWidgetState.didUpdateWidget` omits 16 widget inputs used by `_parseMarkdown()`, leaving rendered trees stale on rebuild — High
- **Location**: `lib/src/widget/widget_state.dart:86-114` (`didUpdateWidget`); `lib/src/widget/widget_state.dart:123-190` (`_parseMarkdown`)
- **Defective code**:
  ```dart
  // widget_state.dart:88-104 checks only: data, styleSheet, selectable, forceStrutHeight,
  // contextMenuBuilder, relaxedEmphasis, anchorLinks, selectionControls, maxLines,
  // overflow, extensionSet, blockSyntaxes, inlineSyntaxes.
  ```
- **Concrete failure scenario**: Updating any of `styleSheetTheme`, `syntaxHighlighter`, `softLineBreak`, `fitContent`, `listItemCrossAxisAlignment`, `imageDirectory`, `imageBuilder`, `imageErrorBuilder`, `videoBuilder`, `checkboxBuilder`, `bulletBuilder`, `builders`, `paddingBuilders`, `(onTapLink != null)`, `onTapText`, or `onSelectionChanged` without changing `data` or `styleSheet` skips `_parseMarkdown()` and keeps stale widgets/closures/tap-target sizing. Probe P19b confirmed toggling `onTapLink` from `null` to non-null left the 48px `_LinkTapTarget` `ConstrainedBox` count at `0` (expected `1`). Note: `onTapLink` callback body updates work dynamically via `widget.onTapLink`, but its nullness (`hasLinkTapHandler`) is baked during `_parseMarkdown()`.
- **Mask**: `test/builder_test.dart:755-757` works around the missing `listItemCrossAxisAlignment` check with `key: UniqueKey()` and a comment admitting the omission.
- **Single-PR fix**: Check all 16 missing fields in `didUpdateWidget` (using `mapEquals` for `builders` and `paddingBuilders`, and `(widget.onTapLink != null) != (oldWidget.onTapLink != null)` for `hasLinkTapHandler`); remove the `UniqueKey()` workaround in `test/builder_test.dart:756` and add update tests for representative inputs including `onTapLink` null→non-null, `syntaxHighlighter`, `styleSheetTheme`, `softLineBreak`, `fitContent`, `builders`, and `paddingBuilders`.
- **Filed as**: #188

### G4. Web `kDefaultImageBuilder` uses `p.join(imageDirectory, uri.toString())`, discarding `imageDirectory` for root-relative image paths — High
- **Location**: `lib/src/_functions_web.dart:53-63` (`kDefaultImageBuilder`)
- **Defective code**:
  ```dart
  if (imageDirectory != null) {
    try {
      fileUri = Uri.parse(p.join(imageDirectory, uri.toString()));
  ```
- **Concrete failure scenario**: On web, `![alt](/img.png)` with `imageDirectory: 'https://localhost'` resolves via `p.join('https://localhost', '/img.png')` → `'/img.png'` (probe P6a), silently discarding the host/scheme — whereas IO (`lib/src/_functions_io.dart:50`) produces `'https://localhost/img.png'`. (Note: `p.join('https://localhost', 'img.png')` returns `'https://localhost/img.png'`, P6b, so only leading-`/` relative paths are dropped; `test/image_test.dart:80` tests `/img.png` with `https://localhost`, which passes on VM/IO and fails on web.)
- **Mask**: `test/image_test.dart:80-89` runs on IO only; `test/_functions_web_test.dart` tests only `data:` URIs and never tests `imageDirectory`.
- **Single-PR fix**: In `lib/src/_functions_web.dart:55`, join via `Uri.parse(imageDirectory).resolveUri(uri)` (or match IO's concatenation when `imageDirectory` has a trailing slash, handling scheme-less paths cleanly — specifically handle `Uri.tryParse(imageDirectory)` with `resolveUri` vs `p.join` for non-URL directories) and add a browser test in `test/_functions_web_test.dart` covering `imageDirectory: 'https://localhost'` with `'/img.png'` and `'img.png'`.
- **Filed as**: #186

### G5. Unguarded `Uri.parse` in IO `kDefaultImageBuilder` and unguarded `UriData` decoding in `_handleDataSchemeUri` throw uncaught `FormatException` during build — High
- **Location**: `lib/src/_functions_io.dart:50` (`kDefaultImageBuilder`); `lib/src/_functions_io.dart:115-123` (`_handleDataSchemeUri`); `lib/src/_functions_web.dart:118-126` (`_handleDataSchemeUri`)
- **Defective code**:
  ```dart
  // lib/src/_functions_io.dart:50 (outside try/catch)
  final Uri fileUri = imageDirectory != null ? Uri.parse(imageDirectory + uri.toString()) : uri;
  // lib/src/_functions_io.dart:116-120 & _functions_web.dart:119-123
  final String mimeType = uri.data!.mimeType;
  if (mimeType.startsWith('image/')) {
    return Image.memory(uri.data!.contentAsBytes(), width: width, height: height, errorBuilder: onError);
  } else if (mimeType.startsWith('text/')) {
    return Text(uri.data!.contentAsString());
  }
  ```
- **Concrete failure scenario**:
  - Probe P21c: `MarkdownBody(data: '![a](foo.png)', imageDirectory: 'http://[::1]:bad/')` throws uncaught `FormatException: Invalid port (at character 14)` during widget build (unlike `_functions_web.dart:54-63`, which catches it and invokes `onError`).
  - Probe P7b: `Uri.parse('data:image/png;base64,!!!INVALID!!!').data!.contentAsBytes()` throws uncaught `FormatException: Invalid base64 data`.
  - Probe P7c & P21e: `MarkdownBody(data: '![a](data:text/plain,%FF)')` throws uncaught `FormatException: Invalid value in input: 255`.
- **Mask**: No test supplies a malformed `imageDirectory`, malformed `data:image/*;base64,...`, or invalid UTF-8 `data:text/*,%FF` URI.
- **Single-PR fix**: Wrap `Uri.parse` in `_functions_io.dart:50` inside a `try/catch` routing errors to `onError` via `Builder` (matching `_functions_web.dart:54-63`), and wrap `uri.data` / `contentAsBytes()` / `contentAsString()` in both `_handleDataSchemeUri` implementations in `try/catch` routing errors to `onError` via `Builder`. Add tests in `test/_functions_io_test.dart` and `test/_functions_web_test.dart`.
- **Filed as**: #189

### G6. `_AnchorScroller._revealAnchor` returns from the "built" branch without setting `revealed = true`, so `finally` jumps back to `original` — High
- **Location**: `lib/src/widget/anchor_scroller.dart:185-196` (`_revealAnchor`)
- **Defective code**:
  ```dart
        if (targetIndex < built.$1) {
          high = position.pixels;
        } else if (targetIndex > built.$2) {
          low = position.pixels;
        } else {
          // Built: the next layout pass attaches its context and
          // ensureVisible finishes the job.
          return;
        }
      }
    } finally {
      if (!revealed && key.currentContext == null && isMounted() && generation == _anchorScrollGeneration) {
        position.jumpTo(original);
      }
    }
  ```
- **Concrete failure scenario**: Whenever the binary search lands on an offset where `built.$1 <= targetIndex <= built.$2` while `key.currentContext` is still `null` (the exact condition described by the comment on lines 190–191), returning leaves `revealed == false`. The `finally` block immediately executes `position.jumpTo(original)`, discarding the probe offset and un-building the target heading before `Scrollable.ensureVisible` in `_scrollToAnchor` can attach/scroll to it.
- **Mask**: `test/anchor_test.dart` covers targets whose `key.currentContext` attaches on the same `endOfFrame` (hitting line 177 `revealed = true`), never the delayed-context branch on line 192.
- **Single-PR fix**: Set `revealed = true;` before `return;` at line 192 (or await one additional frame and re-check `key.currentContext != null` before returning, restoring `original` only if the key truly fails to attach). Add a widget test covering the delayed-attach case or custom-builder-free `built.$1 <= targetIndex <= built.$2` path.
- **Filed as**: #190

### G7. `_buildImage` force-casts `_linkHandlers.last as TapGestureRecognizer`, violating `MarkdownBuilderDelegate.createLink`'s `GestureRecognizer` contract — Medium
- **Location**: `lib/src/builder.dart:35` (`MarkdownBuilderDelegate.createLink`); `lib/src/builder/element_build_ops.dart:95-100` (`_buildImage`)
- **Defective code**:
  ```dart
  // lib/src/builder.dart:35
  GestureRecognizer createLink(String text, String? href, String title);
  // lib/src/builder/element_build_ops.dart:95-100
  if (_linkHandlers.isNotEmpty) {
    final TapGestureRecognizer recognizer = _linkHandlers.last as TapGestureRecognizer;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: recognizer.onTap, child: child),
    );
  }
  ```
- **Concrete failure scenario**: Probe P17j: Any custom `MarkdownBuilderDelegate` returning a non-`TapGestureRecognizer` subclass (e.g., `LongPressGestureRecognizer`) crashes with `_TypeError: type 'LongPressGestureRecognizer' is not a subtype of type 'TapGestureRecognizer' in type cast` on 100% of linked images (`[![alt](img)](url)`).
- **Mask**: No test invokes `MarkdownBuilder` with a `MarkdownBuilderDelegate` returning a non-`TapGestureRecognizer`.
- **Single-PR fix**: Pattern-match `final GestureRecognizer recognizer = _linkHandlers.last;` and wire `onTap: recognizer is TapGestureRecognizer ? recognizer.onTap : null` (avoiding an unsafe cast), keeping `MouseRegion` only when tappable (or returning `child` when not a `TapGestureRecognizer`). Add a regression test in `test/builder_test.dart`.
- **Filed as**: #191

### G8. `_tables.single` crashes with `StateError` on nested tables — Medium
- **Location**: `lib/src/builder/build_ops.dart:123,133` (`visitElementBefore`); `lib/src/builder/close_ops.dart:227` (`visitElementAfter`)
- **Defective code**:
  ```dart
  // build_ops.dart:123,133
  final int length = _tables.single.rows.length;
  ...
  _tables.single.rows.add(_TableRow(decoration: decoration));
  // close_ops.dart:227
  _tables.single.rows.last.children.add(child);
  ```
- **Concrete failure scenario**: Probe P17e: Passing a nested `table` inside a `td` (reachable via a custom `BlockSyntax` or direct `MarkdownBuilder.build(nodes)`) throws `StateError: Bad state: Too many elements` even though `_tables` is a `List<_TableElement>` stack and `_buildTable()` (`element_build_ops.dart:26`) already pops with `_tables.removeLast()`.
- **Mask**: No test constructs a nested `table` AST node.
- **Single-PR fix**: Replace all three `_tables.single` reads with `_tables.last`, and add a nested-table regression test in `test/builder_test.dart`.
- **Filed as**: #192

### G9. Unchecked AST force-unwraps and `.last` reads in `MarkdownBuilder` crash on valid/custom `md.Element` trees — Medium
- **Location**: `lib/src/builder/build_ops.dart:116` (`int.parse(element.attributes['start']!)`); `lib/src/builder/close_ops.dart:56` (`element.children!.isEmpty`); `lib/src/builder/close_ops.dart:197` (`element.attributes['src']!`); `lib/src/builder/close_ops.dart:241` (`current.children.last` on `sup`)
- **Defective code**:
  ```dart
  start = int.parse(element.attributes['start']!) - 1;          // build_ops.dart:116
  if (element.children!.isEmpty) { ... }                          // close_ops.dart:56
  _buildImage(element.attributes['src']!, ...);                   // close_ops.dart:197
  final Widget c = current.children.last;                         // close_ops.dart:241
  ```
- **Concrete failure scenario**: Probes P17f–i: `md.Element.empty('img')` throws `_TypeError`; `md.Element('sup', [])` throws `StateError: No element`; `md.Element.empty('li')` throws `_TypeError`; `md.Element('ol', ..., {'start': 'abc'})` throws `FormatException`. Any custom `BlockSyntax`/`InlineSyntax` or direct `MarkdownBuilder` consumer emitting these legal `markdown` package AST nodes crashes `build()`.
- **Mask**: All tests rely on standard GFM AST nodes where `markdown` always populates `src`, `children`, and `\d{1,9}` `start`.
- **Single-PR fix**: Guard each site: `final int? parsed = int.tryParse(element.attributes['start']!); if (parsed != null) start = parsed - 1;`; `final List<md.Node>? liChildren = element.children; final md.Node? el = (liChildren != null && liChildren.isNotEmpty) ? liChildren[0] : null;`; `final String? src = element.attributes['src']; if (src != null) ...`; `if (current.children.isNotEmpty)` before `current.children.last` on `sup`. Add regression tests in `test/builder_test.dart`.
- **Filed as**: #193

### G10. `extractTextFromElement` coerces `null` child results to literal `"null"` via `.join()` — Medium
- **Location**: `lib/src/builder/build_ops.dart:175-178` (`extractTextFromElement`)
- **Defective code**:
  ```dart
  String? extractTextFromElement(md.Node element) {
    return element is md.Element && (element.children?.isNotEmpty ?? false)
        ? element.children!.map((md.Node e) => e is md.Text ? e.text : extractTextFromElement(e)).join()
        : (element is md.Element && (element.attributes.isNotEmpty) ? element.attributes['alt'] : '');
  }
  ```
- **Concrete failure scenario**: Probe P17k: For an `<a>` element containing `md.Text('foo ')` and a nested empty `md.Element('a', [], {'href': 'https://x.test'})`, the inner call returns `null` (attributes non-empty, no `'alt'`), and Dart's `Iterable.join()` converts `null` to `'null'`, yielding `'foo null'` as the link text delivered to `onTapLink`.
- **Mask**: `test/link_test.dart` tests empty top-level links (`[](/uri "title")`) and image links (`alt` present), never a nested empty element with attributes lacking `alt`.
- **Single-PR fix**: Map child results with `?? ''` inside `.join()` (`(e is md.Text ? e.text : extractTextFromElement(e)) ?? ''`) so missing nested alt text becomes empty string rather than `'null'`, preserving the top-level `null` return for empty links without children. Add a regression test in `test/builder_test.dart`.
- **Filed as**: #194

### G11. `_getInlineSpansFromSpan` inverts style merge precedence and drops `children`/`mouseCursor`, and `_mergeSimilarTextSpans` omits `mouseCursor` — Medium
- **Location**: `lib/src/builder/layout_ops.dart:109-127` (`_getInlineSpansFromSpan`); `lib/src/builder/layout_ops.dart:271-284` (`_mergeSimilarTextSpans`)
- **Defective code**:
  ```dart
  // layout_ops.dart:118-123
  return TextSpan(
    text: childSpan.text,
    recognizer: childSpan.recognizer,
    semanticsLabel: childSpan.semanticsLabel,
    style: childSpan.style?.merge(span.style),
  );
  // layout_ops.dart:271-284
  final bool matchStyle =
      nextChild.recognizer == previous.recognizer &&
      nextChild.semanticsLabel == previous.semanticsLabel &&
      nextChild.style == previous.style;
  if (matchStyle) {
    mergedSpans.add(TextSpan(
      text: previous.toPlainText() + nextChild.toPlainText(),
      recognizer: previous.recognizer,
      semanticsLabel: previous.semanticsLabel,
      style: previous.style,
    ));
  }
  ```
- **Concrete failure scenario**: When a custom `MarkdownElementBuilder` returns a `TextSpan` with `children` carrying a parent style (e.g., `color: red`) and a child `TextSpan` with `style: null` or `fontWeight: bold`, `childSpan.style?.merge(span.style)` returns `null` when `childSpan.style` is `null` (dropping parent style completely) and lets parent override child when both are non-null (inverted precedence vs Flutter's `parent.merge(child)`). Both methods also drop `mouseCursor` (note: Flutter's `TextSpan` defaults `mouseCursor` to `SystemMouseCursors.click` when `recognizer != null`, so default link cursors survive — verified in probe P20d — but custom `mouseCursor` values and `locale`/`spellOut` are dropped), and `_getInlineSpansFromSpan` drops nested `childSpan.children` beyond depth 1.
- **Mask**: No test returns a styled parent `TextSpan` with nested styled/unstyled children or custom `mouseCursor` from an element builder.
- **Single-PR fix**: In `_getInlineSpansFromSpan`, compute `final TextStyle? merged = span.style == null ? childSpan.style : span.style!.merge(childSpan.style);`, recurse when `childSpan.children != null`, and preserve `mouseCursor: childSpan.mouseCursor ?? span.mouseCursor` and `recognizer: childSpan.recognizer ?? span.recognizer`. In `_mergeSimilarTextSpans`, include `nextChild.mouseCursor == previous.mouseCursor` and forward `mouseCursor: previous.mouseCursor` (and skip merging if either span has non-null `children`). Add unit/widget tests in `test/builder_test.dart`.
- **Filed as**: #195

### G12. `_lineHeight()` ignores `styleSheet.textScaler`, mis-sizing preserved blank lines — Medium
- **Location**: `lib/src/builder/layout_ops.dart:45-56` (`_lineHeight`)
- **Defective code**:
  ```dart
  final TextPainter painter = TextPainter(
    text: TextSpan(text: ' ', style: styleSheet.p),
    textDirection: Directionality.maybeOf(delegate.context) ?? TextDirection.ltr,
    textScaler: MediaQuery.maybeTextScalerOf(delegate.context) ?? TextScaler.noScaling,
  )..layout();
  ```
- **Concrete failure scenario**: Probe P23: With `MediaQueryData(textScaler: TextScaler.linear(1.0))` and `MarkdownStyleSheet(blockSpacing: 0, p: TextStyle(fontSize: 10), textScaler: TextScaler.linear(3.0))`, preserved blank lines render at `14.0` px instead of the actual rendered `3x` line height `43.0` px (3x too short), because `_lineHeight()` ignores `styleSheet.textScaler`.
- **Mask**: `test/line_break_test.dart:288-340` tests preserved blank lines only at the default `TextScaler` where `styleSheet.textScaler` matches `MediaQuery`.
- **Single-PR fix**: Use `styleSheet.textScaler ?? MediaQuery.maybeTextScalerOf(delegate.context) ?? TextScaler.noScaling` at `lib/src/builder/layout_ops.dart:50`, and add a widget test verifying blank-line height follows `styleSheet.textScaler`.
- **Filed as**: #196

### G13. `NewlineJoiningSelectionDelegate.getSelectedContent()` emits block separators for empty `Selectable` content — Medium
- **Location**: `lib/src/selection_join.dart:57-98` (`getSelectedContent`)
- **Defective code**:
  ```dart
  for (final ({Selectable selectable, SelectedContent content}) part in parts) {
    ...
    if (previous != null && first != null) {
      if (first.top >= previous.bottom - _sameLineTolerance) {
        buffer.write(first.top - previous.bottom > (blankLineGap ?? defaultBlankLineGap) ? '\n\n' : '\n');
        endsWithSpace = false;
      } else if (!endsWithSpace) { ... }
    }
    final String text = part.content.plainText;
    buffer.write(text);
    if (text.isNotEmpty) { endsWithSpace = text.endsWith(' '); }
    previous = last;
  }
  ```
- **Concrete failure scenario**: Probe P15: Three vertically stacked selectables `('a', '', 'b')` spaced > `defaultBlankLineGap` apart join as `'a\n\n\n\nb'` (four newlines instead of two), because separators are emitted before checking whether `part.content.plainText` is empty.
- **Mask**: `test/selection_join_test.dart:51-60` only tests an empty selectable placed horizontally after `'a '` (where `endsWithSpace` is already `true`), never stacked vertically or after a non-space character.
- **Single-PR fix**: Filter `parts` to `content.plainText.isNotEmpty` (or `continue` before separator emission when `part.content.plainText.isEmpty`), and add vertical and horizontal empty-middle-selectable tests in `test/selection_join_test.dart`.
- **Filed as**: #197

### G14. `_RelaxedStrongEmphasisSyntax._relaxes` mis-handles escaped backslashes (`\\**`) and splits UTF-16 surrogate pairs — Medium
- **Location**: `lib/src/widget/syntaxes.dart:73-97` (`_relaxes`); `lib/src/widget/syntaxes.dart:103-105` (`_canOpen`); mask at `test/relaxed_emphasis_test.dart:173-180`
- **Defective code**:
  ```dart
  // syntaxes.dart:75-80
  if (start > 0 && source[start - 1] == '\\') {
    return false;
  }
  final String content = match[1]!;
  final String first = content.substring(0, 1);
  final String last = content.substring(content.length - 1);
  // syntaxes.dart:94
  final String next = source.substring(after, after + 1);
  // syntaxes.dart:104
  final String? before = start == 0 ? null : source.substring(start - 1, start);
  ```
- **Concrete failure scenario**:
  - Probe P24: In CommonMark, `\\**"본"**처럼` is a literal escaped backslash followed by an unescaped strong emphasis opener `**`. `EscapeSyntax` consumes `\\`, leaving `parser.pos == 2`, where `source[1] == '\\'`. Line 75 sees a single preceding `'\\'` and wrongly rejects the opener, rendering literal `\**"본"**처럼` (weight 400).
  - Probe P9: `content.substring(0, 1)`, `content.substring(length - 1)`, `source.substring(after, after + 1)`, and `source.substring(start - 1, start)` slice single UTF-16 code units instead of Unicode code points (e.g., on `**"책"**𠮷`, `substring(7, 8)` produces lone high surrogate `[55362]` instead of rune `U+20BB7`).
- **Mask**: **Asserts the bug** — `test/relaxed_emphasis_test.dart:173-180` (`'a backslash-escaped backslash still protects the opener'`) asserts `expect(styledText(span, bold: true), isEmpty)` on `r'\\**"본"**처럼'`.
- **Single-PR fix**: Count consecutive preceding backslashes (`int bs = 0; while (start - 1 - bs >= 0 && source[start - 1 - bs] == '\\') bs++; if (bs.isOdd) return false;`), replace the four single-code-unit `substring` calls with `content.characters.first`/`last` or rune-safe helpers (`String.fromCharCode(source.runes...)` / `codePointBefore` & `codePointAt` using UTF-16 surrogate checks so zero new dependency is needed), and fix `test/relaxed_emphasis_test.dart:173-180` to assert bold `"본"` with literal leading `\`, plus add a 3-backslash `\\\**"본"**처럼` negative control and a surrogate-pair test.
- **Filed as**: #198

### G15. `MarkdownStyleSheet.merge` force-unwraps nullable receiver `TextStyle` fields and crashes on sparse style sheets — Medium
- **Location**: `lib/src/style_sheet/sheet_methods.dart:293-324` (`_mergeImpl`)
- **Defective code**:
  ```dart
  a: sheet.a!.merge(other.a),
  p: sheet.p!.merge(other.p),
  code: sheet.code!.merge(other.code),
  ... // h1..h6, em, strong, del, blockquote, img, checkbox, listBullet, tableHead, tableBody
  ```
- **Concrete failure scenario**: Probe P5: `MarkdownStyleSheet(p: const TextStyle(fontSize: 12)).merge(MarkdownStyleSheet(p: const TextStyle(fontSize: 14)))` throws `_TypeError: Null check operator used on a null value` on `sheet.a!`. Every sparse `MarkdownStyleSheet` created via the public default constructor crashes `merge()`.
- **Mask**: Every `merge` test in `test/style_sheet_test.dart` calls `merge` on `MarkdownStyleSheet.fromTheme(...)`, never on a sparse `MarkdownStyleSheet(...)`.
- **Single-PR fix**: Use null-safe merging for every `TextStyle?` field in `_mergeImpl`: `sheet.a == null ? other.a : sheet.a!.merge(other.a)` (or a private local helper `TextStyle? _mergeStyle(TextStyle? base, TextStyle? overlay) => base == null ? overlay : base.merge(overlay);`). Add sparse-sheet `merge` tests in `test/style_sheet_test.dart`.
- **Filed as**: #199

### G16. `MarkdownBuilder` force-unwraps nullable `MarkdownStyleSheet` fields and crashes on sparse style sheets — Medium
- **Location**: `lib/src/builder/element_build_ops.dart:11,112,115-116,128,146,154,191,195`; `lib/src/builder/close_ops.dart:82,89-91,131-132`; `lib/src/builder/layout_ops.dart:235-247`
- **Defective code**:
  ```dart
  final TableColumnWidth columnWidth = styleSheet.tableColumnWidth!;              // element_build_ops.dart:11
  decoration: styleSheet.blockquoteDecoration!,                                   // close_ops.dart:131
  child: Padding(padding: styleSheet.blockquotePadding!, child: child),           // close_ops.dart:132
  styleSheet.listIndent! + styleSheet.listBulletPadding!.left + ...               // close_ops.dart:82,89-91
  return styleSheet.pPadding!; // and h1Padding!..h6Padding!                      // layout_ops.dart:235-247
  ```
- **Concrete failure scenario**: Probes P17a–d: Calling the public `MarkdownBuilder` directly with `styleSheet: MarkdownStyleSheet()` throws `_TypeError: Null check operator used on a null value` on `p`, `h1`–`h6`, `ul`/`ol`/`li`, `checkbox`, `table`, and `blockquote`.
- **Mask**: Every direct `MarkdownBuilder` caller in tests/example passes `MarkdownStyleSheet.fromTheme(Theme.of(context))`.
- **Single-PR fix**: Provide safe defaults at each read site (`?? EdgeInsets.zero`, `?? 0`, `?? const FlexColumnWidth()`, `?? const BoxDecoration()`, `?? const TextStyle()`, nullable `size`/`color` on `Icon`), matching `MarkdownStyleSheet`'s nullable constructor signature. Add direct `MarkdownBuilder` tests with `MarkdownStyleSheet()` in `test/builder_test.dart`.
- **Filed as**: #200

### G17. `example/test/example_verification_test.dart` REQ-05 passes `String` regex patterns to `PatternSyntaxHighlighter`, masking zero-match highlighting — Medium
- **Location**: `example/test/example_verification_test.dart:232-246`
- **Defective code**:
  ```dart
  final patternHighlighter = PatternSyntaxHighlighter(
    rules: <SyntaxHighlightRule>[
      const SyntaxHighlightRule(
        pattern: r'//.*',
        style: TextStyle(color: Color(0xFF888888)),
      ),
      const SyntaxHighlightRule(
        pattern: r'\b(final|return)\b',
        style: TextStyle(color: Color(0xFF0000FF)),
      ),
    ],
  );
  final span = patternHighlighter.format('final x = 1; // return');
  expect(span.toPlainText(), 'final x = 1; // return');
  ```
- **Concrete failure scenario**: Probe P27: In Dart, `String.allMatches` performs literal substring matching, not regular-expression matching. Both rules match zero characters (`children count: 1, colors: [null]`), yet REQ-05 prints `[PASS] REQ-05: Syntax highlighting` because it only asserts `span.toPlainText()`.
- **Mask**: Never inspects the artifact (asserts plain text only, never checks child span styles/colors).
- **Single-PR fix**: Replace both string literals with `RegExp(r'//.*')` and `RegExp(r'\b(final|return)\b')` (removing `const` on the list/rules) and assert the matched child spans carry `Color(0xFF0000FF)` for `'final'` and `Color(0xFF888888)` for `'// return'`.
- **Filed as**: #201

### G18. `.github/workflows/publish.yaml` runs `flutter pub get` without `--enforce-lockfile` and publishes with no clean-checkout gate — High
- **Location**: `.github/workflows/publish.yaml:25-30`
- **Defective code**:
  ```yaml
      - name: Install dependencies
        run: flutter pub get
      - name: Publish
        run: flutter pub publish --force
  ```
- **Concrete failure scenario**: Pushing a `vX.Y.Z` tag irreversibly runs `flutter pub publish --force` directly after an unlocked `flutter pub get`, with no `--enforce-lockfile`, no `flutter analyze`, no `flutter test`, no `api_snapshot.dart --check`, and no `flutter pub publish --dry-run`. This violates the fleet `RELEASE GATE` rule in `~/.agents/AGENTS.md` and can publish a tag whose HEAD was never certified by CI (HEAD `b8b2765` itself has a `cancelled` CI run!).
- **Mask**: No workflow test or release-dry-run gate executes `publish.yaml` preflight checks before tag push.
- **Single-PR fix**: Update `.github/workflows/publish.yaml` to run `flutter pub get --enforce-lockfile`, `sh ./scripts/format.sh --set-exit-if-changed`, `flutter analyze --fatal-infos --no-pub .`, `dart run scripts/api_snapshot.dart --check`, `flutter test --concurrency=2 --no-pub`, and `flutter pub publish --dry-run` before `flutter pub publish --force` (keeping OIDC `id-token: write` least-privilege permissions).
- **Filed as**: #202

### G19. CI and local gate pin drift across `.github/workflows/ci.yml` and `scripts/local_ci.sh` — Medium
- **Location**: `.github/workflows/ci.yml:20,46,120` (missing trailing newline); `scripts/local_ci.sh:3,9`
- **Defective code**:
  ```yaml
  # ci.yml:20
    uses: arrrrny/zuraffa_ci/.github/workflows/reusable-flutter.yml@b104cb46db9ba942a1c5b1728276f7532f0b2d0f # v1.5.7
  # ci.yml:46
        run: dart pub global activate zuraffa_codegen 8.0.0-dev.69
  ```
  ```sh
  # scripts/local_ci.sh:9
  : "${ZURAFFA_CI_VERSION:=^1.4.0}"
  ```
- **Concrete failure scenario**: `pubspec.yaml` declares `version: 8.0.0-dev.70` and `zuraffa_ci: ^1.5.8`, while `ci.yml` activates `zuraffa_codegen 8.0.0-dev.69` (behind the repo version) and pins `reusable-flutter.yml` to `v1.5.7`, and `scripts/local_ci.sh` defaults `ZURAFFA_CI_VERSION` to `^1.4.0` (allowing older `zuraffa_ci` engines than `pubspec.yaml` requires). Note: the 6 consecutive `cancelled` runs on `master` (HEAD `b8b2765`) and 13 prior `failure` runs are tracked under open `#181` (do not duplicate `#181`).
- **Mask**: `ci.yml` has no pin-consistency check against `pubspec.yaml`.
- **Single-PR fix**: Align `zuraffa_codegen` pin in `ci.yml:46` to `8.0.0-dev.70` (or verify published version first), update `ZURAFFA_CI_VERSION` default in `scripts/local_ci.sh:3,9` to `^1.5.8` (and bump `ci.yml:20` SHA to the matching `zuraffa_ci` release tag when available), and add the missing trailing newline to `ci.yml`.
- **Filed as**: #203

### G20. Documentation drift: phantom symbols (`MarkdownRaw`, `MarkdownStyle`), false SDK theme claim, stale repo/branch/workflow/version references — Low (bundled chore)
- **Location**: `README.md:48,74-75,83,117-120,173-174,223-225,233,478`; `CONTRIBUTING.md:1-133`; `PUBLISH.md:47`; `.fvmrc:2`; `.specify/memory/constitution.md:1-50`
- **Defective code**:
  - `README.md:48,225,233`: references nonexistent `MarkdownRaw` widget (`grep` confirms 0 hits in `lib/`/`test/`/`example/`).
  - `README.md:223`: references nonexistent `MarkdownStyle` class (actual name: `MarkdownStyleSheet`).
  - `README.md:83`: `zuraffa_markdown: ^8.0.0-dev.1` (violates `PUBLISH.md:43-44`, must track current version `^8.0.0-dev.70`).
  - `README.md:117-120`: falsely claims SDK `MaterialApp` theme cannot be read (contradicts `lib/src/_functions_io.dart:102-104` and `test/theme_family_test.dart:35-48`).
  - `README.md:74-75,173-174`: claims `<br />` / inline HTML are unsupported (contradicts `_BrSyntax` in `lib/src/widget/syntaxes.dart:9-17`, issue #78).
  - `README.md:478`: typo `either https:// or https://`.
  - `CONTRIBUTING.md:1-133`: still names `flutter_markdown_plus`, `foresightmobile/flutter_markdown_plus`, `lib/flutter_markdown_plus.dart`, `.github/workflows/flutter.yaml`, `main`, and `MarkdownRaw`.
  - `PUBLISH.md:47`: stale `zuraffa_ui: ^8.0.0-dev.40 today` (now `^8.0.0-dev.70`).
  - `.fvmrc:2`: pins `"flutter": "3.29.0"` below `pubspec.yaml`'s `>=3.47.0` (and missing trailing newline).
  - `.specify/memory/constitution.md:1-50`: unpopulated `[PROJECT_NAME]` / `[PRINCIPLE_N_NAME]` template.
- **Concrete failure scenario**: Users following `README.md` or `CONTRIBUTING.md` hit compile errors (`MarkdownRaw`/`MarkdownStyle`), wrong repo/branch/workflow instructions, wrong version constraints, or an incompatible Flutter SDK (`3.29.0`) via FVM.
- **Mask**: No doc-symbol or version-sync check runs in CI.
- **Single-PR fix**: Update the doc files, `.fvmrc`, and `PUBLISH.md` to match the live package API, `arrrrny/zuraffa_markdown`, `master`, `.github/workflows/ci.yml`, `8.0.0-dev.70`, and Flutter `>=3.47.0` (and either populate or note `.specify/memory/constitution.md` as template).
- **Filed as**: #204

### G21. Tooling script gaps: unquoted vars in `scripts/format.sh` and omitted supertypes/combinators in `scripts/api_snapshot.dart` — Low (bundled chore)
- **Location**: `scripts/format.sh:13,49`; `scripts/api_snapshot.dart:66,118-130,160-168`
- **Defective code**:
  ```sh
  # scripts/format.sh:49
  dart format $FILES_TO_FORMAT $SET_EXIT_IF_CHANGED
  ```
  ```dart
  // scripts/api_snapshot.dart:66,126-130,160-163
  if (uri == null || !uri.startsWith('src/')) continue;
  ...
  if (declaration.variables.variables.any((variable) => !_isPublic(variable.name.lexeme))) return null;
  ```
- **Concrete failure scenario**: `scripts/format.sh` breaks on Dart filenames containing spaces (word splitting), omits `*.zorphy.dart` and `*.g.theme.dart` from `IGNORED_FILES` (unlike `coverage_floor.dart:17`), and relies on root `analysis_options.yaml` without explicit `-l 120` fallback. `scripts/api_snapshot.dart` omits `extends`/`implements`/`with` clauses (so breaking a class hierarchy passes `--check`), ignores `export` `show`/`hide` combinators, and hides public variables declared in the same statement as a private variable.
- **Mask**: No tests cover `scripts/format.sh` or `scripts/api_snapshot.dart`.
- **Single-PR fix**: Quote expansions via `xargs` or POSIX positional args (without breaking on empty lists) and align `IGNORED_FILES` in `scripts/format.sh`; emit `extends`/`with`/`implements` clauses, honor `show`/`hide` combinators, and filter individual variables in `scripts/api_snapshot.dart`, then regenerate `api.txt` in the same PR.
- **Filed as**: #205

### G22. Example app hygiene: dependency drift, missing `analysis_options.yaml` (6 format warnings), undisposed `ScrollController`, deprecated `withOpacity`, stale doc/typo — Low (bundled chore)
- **Location**: `example/pubspec.yaml:13,17`; missing `example/analysis_options.yaml`; `example/lib/demos/original_demo.dart:99,168`; `example/lib/demos/markdown_body_shrink_wrap_demo.dart:91`; `example/lib/demos/extended_emoji_demo.dart:74`
- **Defective code**:
  - `example/pubspec.yaml:13,17`: `markdown: ^7.3.0` (root `^7.4.0`), `zuraffa_ui: ^8.0.0-dev.66` (root `^8.0.0-dev.70`).
  - `sh ./scripts/format.sh --set-exit-if-changed` emits 6 `Warning: Package resolution error when reading "analysis_options.yaml" file for "example/..."` warnings because `example/` has no `analysis_options.yaml` and does not depend on `flutter_lints`.
  - `example/lib/demos/original_demo.dart:168`: `final ScrollController controller = ScrollController();` on a `StatelessWidget` is never disposed; line 99 cites nonexistent `main.dart#L129`.
  - `example/lib/demos/markdown_body_shrink_wrap_demo.dart:91`: uses deprecated `Colors.grey.withOpacity(0.5)` (hidden by root `analysis_options.yaml`'s `deprecated_member_use: ignore`).
  - `example/lib/demos/extended_emoji_demo.dart:74`: typo `# Using Extened Emoji Syntax`.
- **Concrete failure scenario**: `example/` leaks a `ScrollController` whenever `OriginalMarkdownDemo` is instantiated/discarded, drifts behind root constraints, and pollutes every `dart format` run with 6 resolution warnings.
- **Mask**: Root `analysis_options.yaml` ignores `deprecated_member_use`, and `example/test/app_test.dart` runs without leak tracking on `example/`.
- **Single-PR fix**: Align `example/pubspec.yaml` constraints with root (and refresh `example/pubspec.lock`), add `example/analysis_options.yaml` (with `formatter: page_width: 120` and no unresolved `flutter_lints` include, or add `flutter_lints` dev_dep), convert `OriginalMarkdownDemo` to a `StatefulWidget` disposing `_controller` (and fix `main.dart#L129`), replace `withOpacity(0.5)` with `withValues(alpha: 0.5)`, and fix `'Extened'`.
- **Filed as**: #206

### G23. Test-suite hygiene: dead always-skipped web test, temp-dir leak, duplicate test names, stale assertions/comments/skips — Low (bundled chore)
- **Location**: `test/image_test.dart:113`; `test/coverage_floor_gate_test.dart:31-40`; `test/locks_current_test.dart:35,60`; `test/text_test.dart:94-110`; `test/table_test.dart:134,151,342-375`; `test/uri_test.dart:25,35`; `test/link_test.dart:1604,1784,1891`; `test/emphasis_test.dart:3116`; `mutation-scope.xml:97-268`
- **Defective code**:
  - `test/image_test.dart:113`: `skip: !kIsWeb || !isLinux` evaluates to `true` on every platform (on web `!isLinux` is true; on Linux `!kIsWeb` is true; on macOS both are true).
  - `test/coverage_floor_gate_test.dart:32`: `Directory.systemTemp.createTempSync('coverage_floor_gate_')` never registers `addTearDown(() => dir.deleteSync(recursive: true))`, leaking ~12 temp directories per test run (and per mutant in the mutation sweep).
  - `test/locks_current_test.dart:35,60`: failure messages hardcode stale `^8.0.0-dev.63` and `8.0.0-dev.61`.
  - Duplicate test names: `test/text_test.dart:94` & `103` (`'non-applicable line break'`, identical body); `test/table_test.dart:134` & `151` (`'table scrollbar thumbVisibility should follow stylesheet'`).
  - `test/uri_test.dart:25,35`: typo `data:text/plan` instead of `data:text/plain`.
  - `test/table_test.dart:342-375`: skipped GFM Example 200 with stale expectations (`expectTableSize(1, 3)` for a 3-row 1-column table, `'defghi'`); probe P8 verified `markdown@7.4.0` now parses it cleanly (`<table><thead><tr><th>f|oo</th></tr></thead><tbody><tr><td>b | az</td></tr><tr><td>b <strong>|</strong> im</td></tr></tbody></table>`).
  - `test/link_test.dart:1604,1784,1891`: skipped tests referencing `dart-lang/markdown` #333/#335/#336 (probe P8b showed `[foo][bar]\n\n[bar]: /url "title"` parses cleanly in `markdown@7.4.0`).
  - `mutation-scope.xml:97-268`: stale comments referencing `builder.dart`/`widget.dart` instead of split parts and `47 test files` / `707 passing tests` (tree now has 59 `*_test.dart` files and 795 passing tests).
- **Concrete failure scenario**: One test silently never executes on any platform, `coverage_floor_gate_test.dart` leaks temp dirs on every run and mutation cycle, and stale skips/messages mislead maintainers.
- **Mask**: Not applicable (these are test-suite defects themselves).
- **Single-PR fix**: Change `image_test.dart:113` skip to `!kIsWeb`, add `addTearDown(() => dir.deleteSync(recursive: true))` in `coverage_floor_gate_test.dart`, update `locks_current_test.dart` messages, remove/rename duplicate test entries, fix `text/plan` → `text/plain`, un-skip and fix `table_test.dart:342-375` (and re-check `link_test.dart` #333/#335/#336 under `markdown@7.4.0`), and refresh stale comments in `mutation-scope.xml`.
- **Filed as**: #207

## 3. Not verified

- **Android on-device integration tests (`example/integration_test/`)**: no Android emulator available on this host; `integration_test.sh` was not executed.
- **Web browser runtime tests (`test/_functions_web_test.dart`)**: Chrome/web test runner was not executed; `p.join` root-relative behavior (G4) and `_handleDataSchemeUri` exceptions (G5) were verified via `package:path@1.9.1` and `Uri.parse` probes on VM.
- **Mutation sweep (`./scripts/mutation_gate.sh`)**: not run (multi-hour 4-shard CI sweep); scope registration and `mutation-weights.txt` diffs were checked statically (only `_functions_web.dart` is intentionally excluded).
- **Coverage floor run (`./scripts/check_coverage.sh`)**: not run locally (see open `#183` for the 2700s step-timeout issue under load).
- **`zfa proof check` and `zfa tdd verify --branch`**: not run because `zuraffa_codegen` global activation was not modified on this machine; `ci.yml:46` pin mismatch is reported in G19.
- **Exact `dart-lang/markdown` #333/#335/#336 test cases in `test/link_test.dart:1604,1784,1891`**: only representative probe P8b (`#333`-shaped ref link) was tested; the full skipped test bodies should be re-run individually in the G23 PR.
- **`_LinkTapTarget` hit-testing when a selectable link is scrolled out of a `maxLines`-clipped `RenderEditable`**: static reading suggests `_expandedRect` clamps to `size` without clipping to visible line bounds, but no runtime probe confirmed a mis-hit; not filed.
- **`_AnchorScroller` behavior inside nested `CustomScrollView` / `NestedScrollView` layouts**: not probed.
- **`markdownAnchorId` on headings containing literal `<T>` generics** (probe P10 returned `"use--and-"` because `_htmlTag` treats `<t> and <u>` as HTML tag): documented trade-off of regex HTML stripping; not filed as a bug.
- **`test/emphasis_test.dart:3116`**: skipped `'No Rule 17 tests implemented'` (upstream `dart-lang/markdown#280`); not verified against `markdown@7.4.0`.
- **Offline `flutter pub get --enforce-lockfile --offline`**: exited 65 (`build 4.0.11 vs 5.0.0`, `mockito 5.8.1 vs 5.9.1`) only because this host's offline pub cache lacked those two versions; online `flutter pub get --enforce-lockfile` passed exit 0.

## 4. Disproved

- **H-ZFA-TOKENS**: Suspected token-key drift between `MarkdownStyleSheet.fromZfaTokens` and `zuraffa_ui@8.0.0-dev.70`. **Disproved** — all 11 keys match `zuraffa_ui-8.0.0-dev.70/lib/src/ast/ui_theme_tokens.dart:83-136`.
- **H-ZURAFAPP**: Suspected `ZuraffaApp` in `README.md:122` was a phantom symbol (initial shell grep failed due to sandbox access to `~/.pub-cache`). **Disproved** — `read_file` on `zuraffa_ui-8.0.0-dev.70/lib/src/identified/app/zuraffa_app.dart` confirms `class ZuraffaApp` exists, and `ZfaTheme`/`ZfaThemeData` are exported via `lib/zuraffa_ui.dart`.
- **H-LOCAL-CI-BIN**: Suspected `scripts/local_ci.sh:13` executed an unrelated `local_ci` binary on `PATH`. **Disproved** — `zuraffa_ci-1.5.8/pubspec.yaml:10-12` explicitly declares `executables: zci: local_ci` and `local_ci: local_ci`.
- **H-LINK-CURSOR-DROP**: Suspected `_mergeSimilarTextSpans` stripped `SystemMouseCursors.click` on normal/escaped links (`r'[a\*b](https://example.com)'`). **Disproved for default link cursor** — probe P20d confirmed `mouseCursor: SystemMouseCursor(click)` survived because `markdown@7.4.0` combined adjacent text and `TextSpan` defaults `mouseCursor` to `click` when `recognizer != null`. Custom non-default `mouseCursor` dropping remains part of G11.
- **H-DATA-IMG-PARSE**: Suspected `MarkdownBody(data: '![a](data:image/png;base64,!!!)')` threw during widget build. **Disproved for 3-char `!!!`** — probe P21d returned `exc: null` (whereas `Uri.parse('data:image/png;base64,!!!INVALID!!!').data!.contentAsBytes()` threw `FormatException` in P7b, and `data:text/plain,%FF` threw in P21e — both kept under G5).
- **H-ANCHOR-DUP**: Suspected `## Foo`, `## Foo-1`, `## Foo` collided in `_registerAnchor`. **Disproved** — `lib/src/builder/build_ops.dart:72-81` loops `while (_usedAnchors.contains(id))`, producing `foo`, `foo-1`, `foo-2`.
- **H-OL-OVERFLOW**: Suspected `12345678901234567890. item` overflowed `int.parse` in `build_ops.dart:116`. **Disproved for standard Markdown** — `markdown-7.4.0/lib/src/patterns.dart:51` caps `listPattern` to `\d{1,9}`. Only custom ASTs with invalid `start` fail (filed under G9).
- **H-IMG-NEG-SIZE**: Suspected `![a](https://example.com/a.png#-10x-20)` threw a layout assertion in `Image.network`. **Disproved** — probe P18 returned `exception: null`.
- **H-EXAMPLE-RESOLVE**: Suspected `example/test/app_test.dart` failed to resolve `package:zuraffa_markdown_example` (initial run executed from repo root). **Disproved** — `cd example && flutter test --concurrency=2 --no-pub` passed (`+11: All tests passed!`).
- **H-EXT-SET-MUTATION**: Suspected `Markdown` mutated `md.ExtensionSet.gitHubFlavored`. **Disproved** — `widget_state.dart:140-150` copies into fresh `<md.BlockSyntax>[...]` and `<md.InlineSyntax>[...]` lists (also guarded by `test/syntax_configuration_test.dart`).
- **H-MUTATION-WEIGHTS**: Suspected split files from `#156`/`#157`/`#158` were missing from `mutation-scope.xml` or `mutation-weights.txt`. **Disproved** — `diff` against `find lib/src -name '*.dart'` shows only `lib/src/_functions_web.dart` excluded (intentionally documented at `mutation-scope.xml:10-14`).
- **H-RELAXED-SURROGATE-CRASH**: Suspected `**"책"**𠮷` failed to bold `"책"` due to surrogate slicing. **Disproved for `𠮷` specifically** — probe P25 bolded `"책"` because neither `unicodeWhitespace` nor `unicodePunctuationPattern` matched the high surrogate `0xD842`; the surrogate-slicing defect itself remains latent (P9) and is tracked in G14.
- **H-API-SNAPSHOT-STALE**: Suspected `api.txt` was stale on HEAD. **Disproved** — `dart run scripts/api_snapshot.dart --check` exited `0` (`api.txt is up to date`).

## 5. Validation run

Executed on clean checkout `b8b2765bc209fe8db76507a9b6ad220e616dbb37` (Flutter 3.50.1 stable / Dart 3.14.0, macOS):

| Command | Exit | Result |
| --- | --- | --- |
| `flutter pub get --enforce-lockfile --offline` | 65 | Offline cache lacked `build 5.0.0` and `mockito 5.9.1` |
| `flutter pub get --enforce-lockfile` | 0 | `Got dependencies!` (root + `./example`; lockfiles untouched) |
| `sh ./scripts/format.sh --set-exit-if-changed` | 0 | `Formatted 119 files (0 changed) in 2.91 seconds` (6 resolution warnings on `example/`) |
| `flutter analyze --fatal-infos --no-pub .` | 0 | `No issues found! (ran in 29.3s)` |
| `dart run scripts/api_snapshot.dart --check` | 0 | `api.txt is up to date` |
| `flutter test --concurrency=2 --no-pub` | 0 | `06:44 +795 ~5: All tests passed!` (wall: 8m45s) |
| `flutter analyze --fatal-infos --no-pub example` | 0 | `No issues found! (ran in 12.8s)` |
| `cd example && flutter test --concurrency=2 --no-pub` | 0 | `00:21 +11: All tests passed!` (wall: 1m38s) |

Last completed CI run on `master`: **`failure`** @ `a1eb58c5ff8b0f62768c3814277394129b8f2b81` (`2026-12-28T13:10:17Z`), followed by **6 consecutive `cancelled` runs** on `master` including HEAD `b8b2765bc209fe8db76507a9b6ad220e616dbb37` (`2026-12-29T01:19:00Z`). All 13 completed runs in the latest 20 concluded `failure`.

Working tree hygiene: `git status --porcelain` was empty throughout the audit (no tracked files edited).

## Appendix: refutation ledger

- `H1`: Global mutable `_kBlockTags` leaks custom block tags across widgets → **VERIFIED** — probe P16 split unrelated widget's `'before *em* after'` into `[before , em,  after]` (G1).
- `H2`: `copyWith` drops `tableScrollbarThumbVisibility` → **VERIFIED** — probe P1 returned `null`, P4 `merge` returned `null` (G2).
- `H3`: `==` omits `tableScrollbarThumbVisibility` → **VERIFIED** — probe P2 `true`, P19c `before=false after=false` (G2).
- `H4`: `==`/`hashCode` disagree on `textScaler` vs `textScaleFactor` → **VERIFIED** — probe P3 `t1 == t2: true`, `hashEqual: false` (G2).
- `H5`: `didUpdateWidget` omits 16 rebuild inputs → **VERIFIED** — `widget_state.dart:88-104`, probe P19b `onTapLink` kept 48px target count `0` (G3).
- `H6`: Web `p.join(imageDirectory, uri)` discards `imageDirectory` on leading `/` → **VERIFIED** — probe P6a returned `'/img.png'` (G4).
- `H7`: IO `Uri.parse` + IO/Web `_handleDataSchemeUri` throw uncaught `FormatException` → **VERIFIED** — probes P7b, P7c, P21c, P21e (G5).
- `H8`: `_AnchorScroller._revealAnchor` line 192 returns with `revealed == false`, rolling back to `original` → **VERIFIED** — `anchor_scroller.dart:189-196` (G6).
- `H9`: `_buildImage` force-casts `GestureRecognizer as TapGestureRecognizer` → **VERIFIED** — probe P17j threw `_TypeError` (G7).
- `H10`: `_tables.single` crashes on nested tables → **VERIFIED** — probe P17e threw `StateError: Too many elements` (G8).
- `H11`: Unchecked AST `!`/`.last`/`int.parse` crash on valid custom nodes → **VERIFIED** — probes P17f–i (G9).
- `H12`: `extractTextFromElement` emits literal `"null"` for nested empty elements with attributes → **VERIFIED** — probe P17k `"foo null"` (G10).
- `H13`: `_getInlineSpansFromSpan` inverts style merge and drops `children`/`mouseCursor`; `_mergeSimilarTextSpans` drops custom `mouseCursor` → **VERIFIED** (G11; default click cursor part **DISPROVED** by P20d).
- `H14`: `_lineHeight()` ignores `styleSheet.textScaler` → **VERIFIED** — probe P23 `14.0` vs `43.0` (G12).
- `H15`: `NewlineJoiningSelectionDelegate` emits separators for empty vertical selectables → **VERIFIED** — probe P15 `'a\n\n\n\nb'` (G13).
- `H16`: `_RelaxedStrongEmphasisSyntax._relaxes` rejects `\\**` and slices UTF-16 code units → **VERIFIED** — probes P24, P9; mask `test/relaxed_emphasis_test.dart:173-180` (G14; `𠮷` bold failure **DISPROVED** by P25).
- `H17`: `MarkdownStyleSheet.merge` crashes on sparse receiver → **VERIFIED** — probe P5 `_TypeError` (G15).
- `H18`: `MarkdownBuilder` crashes on sparse `MarkdownStyleSheet()` → **VERIFIED** — probes P17a–d `_TypeError` (G16).
- `H19`: `example/test/example_verification_test.dart` REQ-05 passes `String` regexes matching nothing → **VERIFIED** — probe P27 `children count: 1, colors: [null]` (G17).
- `H20`: `publish.yaml` lacks `--enforce-lockfile` and clean-checkout release gate → **VERIFIED** — `.github/workflows/publish.yaml:26-30` (G18).
- `H21`: `ci.yml` and `local_ci.sh` pin drift vs `pubspec.yaml` → **VERIFIED** — `ci.yml:20,46,120`, `local_ci.sh:9` (G19).
- `H22`: Docs/FVM/constitution drift and phantom symbols (`MarkdownRaw`, `MarkdownStyle`) → **VERIFIED** — `README.md`, `CONTRIBUTING.md`, `PUBLISH.md`, `.fvmrc`, `constitution.md` (G20).
- `H23`: `scripts/format.sh` unquoted vars and `scripts/api_snapshot.dart` omitted supertypes/combinators → **VERIFIED** (G21).
- `H24`: Example app drift, missing `analysis_options.yaml` (6 warnings), undisposed `ScrollController`, `withOpacity`, typo → **VERIFIED** (G22).
- `H25`: Dead `image_test.dart:113` skip, temp-dir leak, duplicate test names, stale messages/skips/comments → **VERIFIED** — probe P8/P8b (G23).
- `H26`: `fromZfaTokens` token-key drift → **DISPROVED** (`ui_theme_tokens.dart:83-136`).
- `H27`: `ZuraffaApp` phantom symbol → **DISPROVED** (`zuraffa_app.dart`).
- `H28`: `scripts/local_ci.sh` calls unknown `local_ci` binary → **DISPROVED** (`zuraffa_ci-1.5.8/pubspec.yaml:10-12`).
- `H29`: Default link click cursor dropped on escaped link → **DISPROVED** (P20d).
- `H30`: `data:image/png;base64,!!!` crashes `MarkdownBody` → **DISPROVED** for 3-char input (P21d; valid `FormatException` in P7b covered by G5).
- `H31`: Duplicate heading `## Foo` / `## Foo-1` / `## Foo` anchor collision → **DISPROVED** (`build_ops.dart:72-81`).
- `H32`: `ol` `start` integer overflow in standard Markdown → **DISPROVED** (`patterns.dart:51` `\d{1,9}`).
- `H33`: Negative image dimensions throw `Image.network` assertion → **DISPROVED** (P18).
- `H34`: `example/test/app_test.dart` broken package resolution → **DISPROVED** (`cd example && flutter test` passed +11).
- `H35`: `Markdown` mutates `md.ExtensionSet.gitHubFlavored` → **DISPROVED** (`widget_state.dart:140-150`).
- `H36`: Split files missing from mutation registries → **DISPROVED** (diff clean except `_functions_web.dart`).
- `H37`: `api.txt` stale on HEAD → **DISPROVED** (`api_snapshot.dart --check` exit 0).
- `H38`: Android integration tests, web runtime tests, mutation sweep, coverage floor script, `zfa proof check`/`tdd verify` → **UNVERIFIABLE** in this environment (no emulator, web browser runner, multi-hour sweep, or `zuraffa_codegen` global pin).
