When a project is forked, it inherits not just code but also the **open questions, defects, and feature requests** filed against its ancestor. This page explains how `zuraffa_markdown` handles that inheritance: where the backlog came from, how every inherited issue was classified, and how a beginner can read the resulting triage table without getting lost. The single source of truth is the triage ledger at `doc/issue-triage.md`, and every claim in it was checked against the actual code in this fork rather than copied from an upstream changelog.

Sources: [issue-triage.md](doc/issue-triage.md#L1-L10)

## Why There Is an Inherited Backlog at All

`zuraffa_markdown` is a **fork** of `foresightmobile/flutter_markdown_plus` version 1.0.12, re-published as part of the Zuraffa fleet at version 7.6.1. The fork exists for one headline reason: to render correctly inside applications built on the `material_ui` package, which upstream did not support. Because the fork adopts upstream's code, it also adopts upstream's public issue tracker — **99 open upstream issues** at the time of triage. Rather than silently ignoring those reports, the maintainer triaged every one of them, so a reader can see exactly what was fixed, what is planned, and what was deliberately declined.

Sources: [issue-triage.md](doc/issue-triage.md#L1-L10), [CHANGELOG.md](CHANGELOG.md#L10-L16)

The diagram below shows the relationship between the two repositories and how a single upstream report flows through triage into one of three outcomes.

```mermaid
flowchart LR
    U["Upstream tracker<br/>flutter_markdown_plus<br/>99 open issues"] --> T["Triage pass<br/>2026-11-21"]
    T --> F["fixed<br/>already works in 7.6.1"]
    T --> P["planned<br/>accepted into backlog"]
    T --> D["declined<br/>ruled out with a reason"]
    F --> V["Verified against code<br/>not the changelog"]
    P --> PR["Prioritised P0 / P1 / P2"]
    D --> R["Reason recorded<br/>so it can be revisited"]
```

## The Three Dispositions and the Priority Scale

Every inherited issue appears **exactly once** in the ledger, tagged with one of three dispositions. Understanding these three words is the key to reading the whole page, because they answer different questions: `fixed` means "already done", `planned` means "will be built", and `declined` means "deliberately ruled out, with a stated reason that can be revisited later". A declined issue is therefore not a permanent "no" — it is a documented decision.

Sources: [issue-triage.md](doc/issue-triage.md#L28-L34)

Priority is a separate axis applied only to planned work, and it answers "when", not "whether". The table below pairs each disposition and priority with its plain-English meaning so a beginner can interpret any row at a glance.

| Label | Meaning | What it tells you |
| --- | --- | --- |
| `fixed` | Already working in 7.6.1 | The reporter's problem no longer reproduces; the issue is stale relative to the code. |
| `planned` | Accepted into the fork's backlog | It will be built; the priority says when. |
| `declined` | Deliberately ruled out | Not "won't ever reconsider" — a stated reason can be revisited. |
| `P0` | Blocks someone today | The most urgent planned work. |
| `P1` | Next up | Planned work queued after P0. |
| `P2` | Real but not urgent | Genuine improvements with no time pressure. |
| `P3` | Nice to have | Optional polish. |

Sources: [issue-triage.md](doc/issue-triage.md#L28-L34)

## The Triage at a Glance

The ledger opens with two summary tables that count issues by disposition and by priority. These counts are the fastest way to gauge the health of the backlog: the large `planned` bucket shows active investment, while the sizeable `declined` bucket shows disciplined scope control rather than neglect. Note that the totals add to **100**, not 99, because issue #151 was closed upstream as a duplicate of #144 and is included for completeness.

Sources: [issue-triage.md](doc/issue-triage.md#L12-L26)

| Disposition | Count |
| --- | --- |
| `fixed` | 13 |
| `planned` | 44 |
| `declined` | 43 |
| **Total** | **100** (99 open + #151) |

| Priority | Count |
| --- | --- |
| `P0` | 6 |
| `P1` | 18 |
| `P2` | 21 |
| — (declined) | 43 |

Sources: [issue-triage.md](doc/issue-triage.md#L12-L26)

## Fixed in 7.6.1 — Verified, Not Assumed

The `fixed` section is the most important one for a beginner to understand, because it demonstrates the project's **evidence standard**: a fix is only marked "fixed" when the reporter's problem was checked against the fork's actual source code, not inferred from a version note. Several of these fixes are the direct result of the `material_ui` migration — for example, dark-theme support and the blockquote dark-theme gap were both closed because the theme is now resolved from the build context rather than read from a hard-coded colour.

Sources: [issue-triage.md](doc/issue-triage.md#L38-L48)

The table below is a representative slice of the fixed set, showing how each row ties a claim to a concrete location in the code. The full set of thirteen lives in the ledger.

| Issue | Title | Why it is fixed |
| --- | --- | --- |
| #144 | Add material_ui support | The reason the fork exists; the family is resolved from build context. |
| #49 | Expose `contextMenuBuilder` | `MarkdownWidget.contextMenuBuilder` exists and is threaded to the selection toolbar. |
| #95 | `blockquoteDecoration` ignores dark theme | Decoration now derives from `colorScheme.surfaceContainerHighest`. |
| #46 / #57 | Custom builder for `hr` not invoked | `builder.dart` handles `tag == 'hr'` and routes it through `paddingBuilders`. |
| #81 | `shrinkWrap` ignored with single child | `shrinkWrap` defaults `true` and is honoured in the single-child path. |

Sources: [issue-triage.md](doc/issue-triage.md#L42-L56)

I independently confirmed these anchors against the source: `contextMenuBuilder` is declared at `lib/src/widget.dart:264` and threaded at `:402`; `surfaceContainerHighest` drives the blockquote decoration at `lib/src/style_sheet.dart:205-206`; the `hr` branch sits at `lib/src/builder.dart:475-481`; and `shrinkWrap` defaults to `true` at `lib/src/widget.dart:477` and is honoured at `:489`.

Sources: [widget.dart](lib/src/widget.dart#L264-L402), [style_sheet.dart](lib/src/style_sheet.dart#L205-L206), [builder.dart](lib/src/builder.dart#L475-L481), [widget.dart](lib/src/widget.dart#L477-L489)

## Planned Work, Ordered by Priority

The `planned` section is the fork's forward roadmap, grouped by priority and ordered within each group. For a beginner, the practical reading is: **P0 first, then P1, then P2**. The P0 group is small and deliberately focused on the worst failure modes — crashes, silent wrong output, and log spam on valid input — because those erode trust fastest.

Sources: [issue-triage.md](doc/issue-triage.md#L60-L73)

| Priority | Count | Character of the work | Example issues |
| --- | --- | --- | --- |
| P0 | 6 | Crashes, silent mis-parsing, log spam | #122 line breaks, #93 null-safety crash, #63 multi-code-block crash |
| P1 | 18 | Correctness and API gaps | #124 relative anchors, #108 `maxLines`/`overflow`, #116 link cursor |
| P2 | 21 | Real but not urgent | #142 table column width, #109 `StrutStyle`, #53 custom image error builder |

Sources: [issue-triage.md](doc/issue-triage.md#L64-L122)

One subtlety worth flagging for beginners: issue #99 appears in the P1 table but is annotated "(fixed — see above)". This is a deliberate cross-reference so a reader searching the planned list still finds a pointer, and it is explained more fully in the cross-references section below.

Sources: [issue-triage.md](doc/issue-triage.md#L96-L96)

## Declined — and Why Each Was Ruled Out

The `declined` section is what separates a disciplined fork from a wish-list. Each of the 43 declined issues carries a **reason**, so the decision can be revisited if circumstances change. The reasons cluster into a few recognisable patterns, and naming those patterns helps a beginner predict whether a future request is likely to be accepted.

Sources: [issue-triage.md](doc/issue-triage.md#L125-L130)

| Reason pattern | What it means | Example issues |
| --- | --- | --- |
| New heavyweight dependency | A single feature would force a large new package; an extension point already covers it. | #29 SVG, #70 video |
| Deliberately out of scope | The package renders Markdown; it does not colourise code or restrict the grammar. | #117 highlighter, #88 restrict grammar |
| Usage question, not a defect | Answered by the README or an existing builder; no code change needed. | #111 URL params, #91 custom `h1` |
| Flutter's own behaviour | Line-breaking and text layout belong to Flutter, not the renderer. | #86 unicode breaks, #74 inline-code wrap |
| Third-party / unreproducible | Screen-reader behaviour or a report that cannot be reproduced. | #45 VoiceOver, #75 Safari |
| Architectural choice | A deliberate design decision the fork keeps. | #41 `Link` widget, #68 inherited stylesheet |

Sources: [issue-triage.md](doc/issue-triage.md#L131-L173)

The recurring theme is **scope discipline**: heavyweight dependencies such as `flutter_svg` are rejected because a Markdown renderer should stay light, and behaviour that belongs to Flutter's own text engine is declined rather than re-implemented. When a declined issue is really a "how do I do this?" question, the answer is usually one of the extension points covered in the extensibility pages.

Sources: [issue-triage.md](doc/issue-triage.md#L131-L173)

## Cross-References — Pointers, Not Re-declines

A dedicated cross-reference list exists purely so that a reader searching for a title finds a pointer to where the work is actually tracked. The ledger is explicit that **these are not declined** — they are planned items grouped by theme. This matters because a naive search might otherwise make a reader think a popular feature was rejected.

Sources: [issue-triage.md](doc/issue-triage.md#L175-L190)

| Theme | Issues grouped under it |
| --- | --- |
| List spacing API | #19, #43 |
| `maxLines` / `overflow` | #21, #96, #108 |
| Task-list syntax configurability | #32, #113 |
| Blockquote styling and margins | #33, #105, #125 |
| In-page anchors | #40, #124 |
| Text selection | #47, #71, #76, #146 |
| Text alignment | #48, #73, #99 |
| `StrutStyle` / `forceStrutHeight` | #109, #152 |

Sources: [issue-triage.md](doc/issue-triage.md#L175-L190)

## What the Fork Fixes Beyond the Migration

Two inherited issues were resolved **by** the `material_ui` work rather than by a targeted change, which is a useful lesson for beginners: a single architectural improvement can retire several unrelated-looking reports at once. The dark-theme pair (#121 and #95) and the `material_ui` pair (#144 and #151) both fell out of resolving the theme from the build context.

Sources: [issue-triage.md](doc/issue-triage.md#L192-L197)

```mermaid
flowchart TD
    M["material_ui migration<br/>theme resolved from build context"] --> D["Dark theme fixed<br/>#121 / #95"]
    M --> U["material_ui support<br/>#144 / #151"]
    D --> E["blockquote colour no longer hard-coded"]
    U --> F["App keeps its own theme<br/>under SDK MaterialApp"]
```

Sources: [issue-triage.md](doc/issue-triage.md#L192-L197), [CHANGELOG.md](CHANGELOG.md#L10-L16)

## How to Verify a "Fixed" Claim Yourself

The final section of the ledger gives a beginner a concrete, repeatable way to confirm any "fixed" row: a set of one-line `grep` commands that point straight at the relevant code. The guiding rule is that **any "fixed" row you cannot reproduce with a similar one-liner should be filed as a new issue against this fork** — the evidence standard cuts both ways.

Sources: [issue-triage.md](doc/issue-triage.md#L199-L214)

```bash
grep -n "contextMenuBuilder" lib/src/widget.dart           # #49
grep -n "surfaceContainerHighest" lib/src/style_sheet.dart # #95
grep -n "tag == 'hr'" lib/src/builder.dart                 # #46/#57
grep -n "shrinkWrap" lib/src/widget.dart                   # #81
grep -n "textAlign" lib/src/builder.dart                   # #99/#48/#73
grep -n "onSelectionChanged" lib/src/widget.dart           # #62
```

Sources: [issue-triage.md](doc/issue-triage.md#L204-L211)

## Where to Go Next

Having read the triage ledger, a beginner can follow the threads it opens. To understand the fixes that came from the migration, read [Theme Family Detection across material_ui and SDK Themes](9-theme-family-detection-across-material_ui-and-sdk-themes) and [MarkdownStyleSheet Construction, Copying, and Merging](10-markdownstylesheet-construction-copying-and-merging). To see how the declined "use an extension point" answers actually work in code, continue to [Custom Markdown Syntaxes and Extension Sets](11-custom-markdown-syntaxes-and-extension-sets) and [Custom Element, Padding, Image, and Bullet Builders](12-custom-element-padding-image-and-bullet-builders). For the mechanics behind the fixed rendering bugs, the pipeline pages [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction) and [Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics) are the natural next reads.