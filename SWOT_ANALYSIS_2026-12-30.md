# SWOT Analysis — `arrrrny/zuraffa_markdown` @ `b8b2765` (2026-12-30)

- **Repository**: `arrrrny/zuraffa_markdown`
- **Commit (HEAD)**: `b8b2765bc209fe8db76507a9b6ad220e616dbb37` (`master`)
- **Audit date**: `2026-12-30`
- **Run label**: `oracle-whole`
- **Scope inventory** (`find lib test example/lib example/test scripts .github -type f \( -name '*.dart' -o -name '*.sh' -o -name '*.yml' -o -name '*.yaml' \) | sort | tee files.txt | xargs wc -l | tail -n 1`):
  - `27456 total` across `125` files (`lib/`: 28 files / 5,669 LOC; `test/`: 63 `.dart` files; `example/lib/`: 21; `example/test/`: 2; `scripts/`: 9; `.github/`: 2).
  - Read status: 28/28 `lib/`, 9/9 `scripts/`, 2/2 `.github/workflows/`, 21/21 `example/lib/`, 2/2 `example/test/`, 2/2 `example/integration_test/` read whole; 61/63 `test/` Dart files read whole (`test/emphasis_test.dart` and `test/link_test.dart` lines 1–800 read + tails grepped for skips).
- **Resolved dependency pins** (`.dart_tool/package_config.json`, Flutter 3.50.1 / Dart 3.14.0):
  - `markdown@7.4.0`, `material_ui@1.14.0`, `cupertino_ui@1.1.8`, `zuraffa_ui@8.0.0-dev.70`, `zuraffa_core@8.0.0-dev.70`, `meta@1.19.0`, `path@1.9.1`, `analyzer@14.8.0`, `api_summary@1.3.1`, `flutter_lints@6.0.0`, `leak_tracker_flutter_testing@3.0.10`, `mockito@5.9.1`, `build@5.0.0`, `standard_message_codec@0.0.1+5`, `zorphy_annotation@3.11.7`, `zuraffa_ci@1.5.8`, `zuraffa_mutation_gate@0.19.0`, `zuraffa_mutation_test@2.0.7`.
- **Excluded open issues**: `#160`, `#168`, `#181`, `#183` (open PR: `#177`).
- **Last completed CI run on `master`**: **`failure`** @ `a1eb58c5ff8b0f62768c3814277394129b8f2b81` (`2026-12-28T13:10:17Z`), followed by **6 consecutive `cancelled` runs** including HEAD `b8b2765bc209fe8db76507a9b6ad220e616dbb37` (`2026-12-29T01:19:00Z`). All 13 completed runs in the latest 20 concluded `failure`.
- **Local gates on clean HEAD**: `flutter pub get --enforce-lockfile`, `sh ./scripts/format.sh --set-exit-if-changed` (6 warnings on `example/`), `flutter analyze --fatal-infos --no-pub .`, `dart run scripts/api_snapshot.dart --check`, `flutter test --concurrency=2 --no-pub` (`+795 ~5`), `flutter analyze --fatal-infos --no-pub example`, and `cd example && flutter test --concurrency=2 --no-pub` (`+11`) all exited `0`.
- **Companion report**: [ORACLE_AUDIT_REPORT_2026-12-30.md](./ORACLE_AUDIT_REPORT_2026-12-30.md)

---

## Strengths (S)

- **Contract-verified dual theme-family discrimination**: `material_ui@1.14.0` (`Theme.of` returns `ThemeData.fallback()`) and `cupertino_ui@1.1.8` (`CupertinoTheme.of` returns `const CupertinoThemeData()`) confirm null checks cannot separate SDK vs forked themes; `lib/src/_functions_io.dart:100-113` and `lib/src/_functions_web.dart:103-116` use exact ancestor widget types, verified by `test/theme_family_test.dart`.
- **v8 dynamic-UI & token alignment**: All 11 token keys read by `MarkdownStyleSheet.fromZfaTokens` (`lib/src/style_sheet/sheet_builders.dart`) match `ZfaThemeTokens.fromThemeData` in `zuraffa_ui-8.0.0-dev.70/lib/src/ast/ui_theme_tokens.dart:83-136`, and `ZuraffaApp`, `ZfaTheme`, and `ZfaThemeData` are exported by `zuraffa_ui@8.0.0-dev.70`.
- **Clean modular decomposition under 600 LOC**: All 28 `lib/` files stay below the 600-LOC ceiling (max: `lib/src/style_sheet.dart`, 545 LOC). `api.txt` is current (`dart run scripts/api_snapshot.dart --check` exit `0`), and every `lib/src/` file except the intentionally excluded `_functions_web.dart` is registered in `mutation-scope.xml` and `mutation-weights.txt`.
- **Green local baseline with global leak tracking**: Root and example analyze, format, API snapshot, and tests (`+795 ~5` root, `+11` example) pass on `b8b2765`, with `LeakTesting.enable()` active in `test/flutter_test_config.dart:10`.
- **Fail-closed coverage-floor tooling & suite registration guard**: `scripts/coverage_floor.dart` fails closed on missing lcov, `total == 0`, unusable floor, or below-floor coverage (`test/coverage_floor_gate_test.dart`), and `test/all.dart:83-99` enforces that every VM `*_test.dart` file is included in the aggregated mutation-sweep suite.
- **Hardened parser & anchor invariants already in place**: `_registerAnchor` deduplicates colliding slugs (`## Foo`, `## Foo-1`, `## Foo` → `foo`, `foo-1`, `foo-2`); `markdown@7.4.0` caps ordered-list markers to `\d{1,9}` and block nesting to 128; `widget_state.dart:140-150` copies `ExtensionSet` syntax lists instead of mutating shared statics (`test/syntax_configuration_test.dart`); `ZfaMarkdownSlot` reads params safely through `ZfaSlotParams`.

## Weaknesses (W)

- **Shared mutable global state in `MarkdownBuilder`**: `_kBlockTags` is a library-level mutable `List<String>` appended on every `build()` call, leaking custom block tags across unrelated widgets (`#187`).
- **Hand-maintained 60-field `MarkdownStyleSheet` drift**: Manual synchronization across `copyWith`, `_equals`, `_hashCode`, and `_mergeImpl` drops `tableScrollbarThumbVisibility`, violates Dart's `==`/`hashCode` contract on `textScaleFactor`, and force-unwraps 18 nullable `TextStyle?` fields on sparse receivers (`#185`, `#199`).
- **Incomplete widget rebuild invalidation**: `_MarkdownWidgetState.didUpdateWidget` omits 16 `MarkdownWidget` inputs consumed by `_parseMarkdown()` / `MarkdownBuilder` (masked by `UniqueKey()` in `test/builder_test.dart:756`) (`#188`).
- **Diverging IO/Web image & data-URI handlers**: Web `p.join` discards `imageDirectory` on root-relative paths (`/img.png`) (`#186`), while IO `Uri.parse` and IO/Web `_handleDataSchemeUri` throw uncaught `FormatException` instead of invoking `onError` (`#189`).
- **Fragile anchor reveal rollback**: `_AnchorScroller._revealAnchor` returns from the built-index branch with `revealed == false`, causing `finally` to jump back to `original` before `ensureVisible` can run (`#190`).
- **Force-unwraps, unsafe casts, and edge-case builder/selection/syntax bugs**: Unsafe `TapGestureRecognizer` cast (`#191`), `_tables.single` on nested tables (`#192`), unchecked `ol['start']` / `li.children` / `img['src']` / `sup` (`#193`), `"null"` concatenation in `extractTextFromElement` (`#194`), inverted span-style merge precedence & dropped `children`/custom `mouseCursor` (`#195`), `_lineHeight()` ignoring `styleSheet.textScaler` (`#196`), empty-selectable separators in `NewlineJoiningSelectionDelegate` (`#197`), backslash parity & UTF-16 surrogate slicing in `_RelaxedStrongEmphasisSyntax` (`#198`), and sparse `MarkdownStyleSheet()` crashes in `MarkdownBuilder` (`#200`).
- **Masking tests & test/example hygiene gaps**: `REQ-05` passes `String` regexes to `PatternSyntaxHighlighter` and asserts only `toPlainText()` (`#201`), `test/relaxed_emphasis_test.dart:173-180` asserts the `\\**` bug (`#198`), `test/image_test.dart:113` skips unconditionally (`!kIsWeb || !isLinux`), `coverage_floor_gate_test.dart` leaks temp dirs, duplicate test names & stale skips/comments persist (`#207`), and `example/` carries drifted deps, no `analysis_options.yaml` (6 format warnings), an undisposed `ScrollController`, `withOpacity`, and a typo (`#206`).
- **Release, CI-pin, tooling, and documentation drift**: `.github/workflows/publish.yaml` lacks `--enforce-lockfile` and pre-publish gates (`#202`); `ci.yml` and `local_ci.sh` drift behind `pubspec.yaml` (`#203`); `scripts/format.sh` and `scripts/api_snapshot.dart` have quoting/coverage gaps (`#205`); `README.md`, `CONTRIBUTING.md`, `PUBLISH.md`, `.fvmrc`, and `.specify/memory/constitution.md` carry phantom symbols (`MarkdownRaw`, `MarkdownStyle`), a false SDK theme claim, and stale versions (`#204`).

## Opportunities (O)

- **Single-pass `MarkdownBuilder` hardening (`#187`, `#191`–`#196`, `#200`)**: Eliminating global `_kBlockTags`, unsafe casts/force-unwraps, and sparse-sheet crashes makes direct `MarkdownBuilder` usage and custom `BlockSyntax`/`MarkdownElementBuilder` extensions safe across widget instances.
- **Value-object consistency & rebuild reliability (`#185`, `#188`, `#199`)**: Closing `MarkdownStyleSheet` equality/copyWith/merge drift and enumerating all 16 missing `didUpdateWidget` inputs eliminates silent stale renders and unlocks removal of test workarounds like `UniqueKey()`.
- **Platform parity for image & data-URI loading (`#186`, `#189`)**: Aligning web `imageDirectory` resolution and routing malformed URIs to `onError` on both IO and Web establishes one predictable contract.
- **Trustworthy release & verification pipeline (`#201`, `#202`, `#203`, `#205`, `#206`, `#207`)**: Hardening `publish.yaml`, aligning CI/example pins, strengthening `api_snapshot.dart`, fixing `REQ-05` and the always-skipped web test, and cleaning up stale GFM skips turn green checks into high-signal checks.
- **Accurate onboarding docs (`#204`)**: Removing `MarkdownRaw`/`MarkdownStyle` references and fixing the SDK theme claim and `.fvmrc` version immediately eliminates user-facing dead ends.

## Threats (T)

- **Uncertified `master` CI history**: HEAD `b8b2765` sits on top of 6 consecutive `cancelled` runs and 13 prior `failure` runs (tracked in open `#181`); merging without restoring a green hosted baseline masks regressions.
- **Coverage step timeout under host load**: `./scripts/local_ci.sh --job repo-gates` exceeded the 2700s step cap during coverage collection (tracked in open `#183`), leaving coverage unverified on loaded runners.
- **Unprotected irreversible publish workflow**: Pushing a `vX.Y.Z` tag executes unlocked `flutter pub get` followed directly by `flutter pub publish --force` with zero clean-checkout gate (`#202`), risking publishing an uncertified tag.
- **Uncaught runtime crashes from untrusted Markdown or custom extensions**: Malformed `imageDirectory`/`data:` URIs (`#189`), web root-relative image loss (`#186`), cross-widget `_kBlockTags` pollution (`#187`), and sparse-sheet / AST crashes (`#191`–`#194`, `#199`, `#200`) can crash or corrupt host apps at runtime.
- **Silent API-surface regressions**: `scripts/api_snapshot.dart` omits `extends`/`with`/`implements` clauses and `show`/`hide` combinators, so breaking inheritance or re-export filtering passes `--check` (`#205`).
- **Unverified runtime environments**: Android integration tests (no emulator), Chrome web tests (no browser runner), multi-hour mutation sweep, and `zfa proof check`/`tdd verify` were not executed in this audit (not filed: environment constraints; see `ORACLE_AUDIT_REPORT_2026-12-30.md` §3).
- **Host offline pub cache gap**: `flutter pub get --enforce-lockfile --offline` failed exit 65 because this host's cache lacked `build 5.0.0` and `mockito 5.9.1` (not filed: host-local cache state; online `--enforce-lockfile` passed exit 0).

---

## Gap → Issue Index

| Key | Severity | Finding (one line) | Mask | Issue / Status |
| --- | --- | --- | --- | --- |
| G1 | High | `MarkdownBuilder.build` mutates global `_kBlockTags`, leaking custom block tags across widgets | `test/builder_test.dart:695-720` never checks a second widget without the builder | [#187](https://github.com/arrrrny/zuraffa_markdown/issues/187) |
| G2 | High | `MarkdownStyleSheet.copyWith`/`merge` drop `tableScrollbarThumbVisibility`, `==` omits it, `hashCode` disagrees on `textScaleFactor` | `test/table_test.dart:134-166` tests initial render only; `style_sheet_test.dart` omits equality/hash checks | [#185](https://github.com/arrrrny/zuraffa_markdown/issues/185) |
| G3 | High | `_MarkdownWidgetState.didUpdateWidget` omits 16 builder-consumed widget inputs | `test/builder_test.dart:755-757` masks with `key: UniqueKey()` | [#188](https://github.com/arrrrny/zuraffa_markdown/issues/188) |
| G4 | High | Web `kDefaultImageBuilder` uses `p.join`, discarding `imageDirectory` for root-relative paths | `test/image_test.dart:80-89` runs on IO only; `_functions_web_test.dart` omits `imageDirectory` | [#186](https://github.com/arrrrny/zuraffa_markdown/issues/186) |
| G5 | High | Unguarded `Uri.parse` (IO) and `UriData` decoding (IO/Web) throw uncaught `FormatException` | no test covers malformed `imageDirectory`, base64, or `%FF` `data:` URIs | [#189](https://github.com/arrrrny/zuraffa_markdown/issues/189) (depends on `#186`) |
| G6 | High | `_AnchorScroller._revealAnchor` returns from built-index branch with `revealed == false`, rolling back in `finally` | `test/anchor_test.dart` always attaches context on first `endOfFrame` | [#190](https://github.com/arrrrny/zuraffa_markdown/issues/190) |
| G7 | Medium | `_buildImage` force-casts `GestureRecognizer as TapGestureRecognizer` | no test supplies a non-`TapGestureRecognizer` delegate | [#191](https://github.com/arrrrny/zuraffa_markdown/issues/191) |
| G8 | Medium | `_tables.single` throws `StateError` on nested tables | no test builds a nested `table` AST node | [#192](https://github.com/arrrrny/zuraffa_markdown/issues/192) |
| G9 | Medium | Unchecked `ol['start']`, `li.children`, `img['src']`, and `sup` `.last` crash on valid custom ASTs | tests use standard GFM AST nodes only | [#193](https://github.com/arrrrny/zuraffa_markdown/issues/193) |
| G10 | Medium | `extractTextFromElement` joins `null` child results as literal `"null"` | `test/link_test.dart` omits nested empty elements with attributes lacking `alt` | [#194](https://github.com/arrrrny/zuraffa_markdown/issues/194) |
| G11 | Medium | `_getInlineSpansFromSpan` inverts style merge and drops `children`/custom `mouseCursor`; `_mergeSimilarTextSpans` drops custom `mouseCursor` | no test returns parent-styled `TextSpan` with children or custom `mouseCursor` | [#195](https://github.com/arrrrny/zuraffa_markdown/issues/195) |
| G12 | Medium | `_lineHeight()` ignores `styleSheet.textScaler` when sizing preserved blank lines | `test/line_break_test.dart:288-340` tests ambient `MediaQuery` scale only | [#196](https://github.com/arrrrny/zuraffa_markdown/issues/196) |
| G13 | Medium | `NewlineJoiningSelectionDelegate` emits separators for empty selectables | `test/selection_join_test.dart:51-60` tests empty selectable only horizontally after `'a '` | [#197](https://github.com/arrrrny/zuraffa_markdown/issues/197) |
| G14 | Medium | `_RelaxedStrongEmphasisSyntax` mis-handles `\\**` parity and slices UTF-16 code units | `test/relaxed_emphasis_test.dart:173-180` asserts the bug | [#198](https://github.com/arrrrny/zuraffa_markdown/issues/198) |
| G15 | Medium | `MarkdownStyleSheet.merge` force-unwraps 18 nullable `TextStyle?` fields on sparse receivers | `test/style_sheet_test.dart` calls `merge` only on `fromTheme(...)` | [#199](https://github.com/arrrrny/zuraffa_markdown/issues/199) (depends on `#185`) |
| G16 | Medium | `MarkdownBuilder` force-unwraps nullable `MarkdownStyleSheet` fields on sparse sheets | direct `MarkdownBuilder` callers pass `fromTheme(...)` only | [#200](https://github.com/arrrrny/zuraffa_markdown/issues/200) |
| G17 | Medium | `example/test/example_verification_test.dart` REQ-05 passes `String` regexes to `PatternSyntaxHighlighter` | asserts `toPlainText()` only; never checks child span styles | [#201](https://github.com/arrrrny/zuraffa_markdown/issues/201) |
| G18 | High | `.github/workflows/publish.yaml` runs unlocked `flutter pub get` and `flutter pub publish --force` with no gate | no release dry-run or pre-publish check runs | [#202](https://github.com/arrrrny/zuraffa_markdown/issues/202) |
| G19 | Medium | Pin drift in `.github/workflows/ci.yml` (`dev.69`, `v1.5.7`, no EOF newline) and `scripts/local_ci.sh` (`^1.4.0`) | no pin-consistency check against `pubspec.yaml` | [#203](https://github.com/arrrrny/zuraffa_markdown/issues/203) |
| G20 | Low | Doc/FVM/constitution drift (`MarkdownRaw`, `MarkdownStyle`, false SDK theme claim, stale versions, `3.29.0`) | no doc-symbol or version-sync check runs in CI | [#204](https://github.com/arrrrny/zuraffa_markdown/issues/204) |
| G21 | Low | `scripts/format.sh` unquoted vars / missing ignored suffixes; `scripts/api_snapshot.dart` drops supertypes & combinators | no tests cover `scripts/format.sh` or `scripts/api_snapshot.dart` | [#205](https://github.com/arrrrny/zuraffa_markdown/issues/205) |
| G22 | Low | `example/` dep drift, missing `analysis_options.yaml` (6 warnings), undisposed `ScrollController`, `withOpacity`, typo | `deprecated_member_use: ignore` and no leak tracking in `example/test/` | [#206](https://github.com/arrrrny/zuraffa_markdown/issues/206) |
| G23 | Low | Always-skipped `image_test.dart:113`, temp-dir leak, duplicate test names, stale skips/messages/comments | test-suite defects themselves | [#207](https://github.com/arrrrny/zuraffa_markdown/issues/207) |
