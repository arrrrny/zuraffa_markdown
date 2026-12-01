The zuraffa renderer exposes four independent injection points that let a caller replace or decorate the widgets produced during AST traversal without subclassing the renderer itself: a **tag-keyed element builder map**, a **tag-keyed padding builder map**, a **single image builder callback**, and a **single bullet builder callback** (with a parallel checkbox callback). All four are declared on `MarkdownWidget`, forwarded verbatim into `MarkdownBuilder`, and consumed at specific, well-defined points in the visitor. This page documents the exact dispatch order, the lifecycle contract each interface imposes, and the non-obvious precedence rules that determine which hook wins when several could apply to the same tag.

Sources: [widget.dart](lib/src/widget.dart#L203-L226), [builder.dart](lib/src/builder.dart#L103-L148)

## The Four Extension Surfaces

The two maps are keyed by the raw Markdown tag string produced by the `markdown` package, so a key of `'sub'`, `'h2'`, `'img'`, or `'hr'` intercepts that tag wherever it appears in the document. The two callbacks are global singletons for the whole widget subtree: there is exactly one `imageBuilder` and one `bulletBuilder` per `Markdown`/`MarkdownBody` instance, and no per-tag granularity.

| Hook | Type | Granularity | Default when null | Primary consumption site |
| --- | --- | --- | --- | --- |
| `builders` | `Map<String, MarkdownElementBuilder>` | per tag | element's children rendered normally | `visitElementBefore`, `visitText`, `visitElementAfter` |
| `paddingBuilders` | `Map<String, MarkdownPaddingBuilder>` | per tag | `EdgeInsets.zero` / style sheet padding | `visitElementAfter`, `_addAnonymousBlockIfNeeded` |
| `imageBuilder` | `MarkdownImageBuilder` = `Widget Function(Uri, String?, String?)` | per widget | `kDefaultImageBuilder` | `_buildImage` |
| `bulletBuilder` | `MarkdownBulletBuilder` = `Widget Function(MarkdownBulletParameters)` | per widget | `'•'` or `'${index+1}.'` text | `_buildBullet` |
| `checkboxBuilder` | `MarkdownCheckboxBuilder` = `Widget Function(bool)` | per widget | `Icon` from `styleSheet.checkbox` | `_buildCheckbox` |

Sources: [widget.dart](lib/src/widget.dart#L37-L50), [widget.dart](lib/src/widget.dart#L284-L317), [builder.dart](lib/src/builder.dart#L601-L681)

## Dispatch Order Inside the Visitor

The decisive architectural fact is that **element builders are consulted before any built-in tag handling**, at both the opening and closing edge of an element. A registered builder therefore does not extend the default rendering; it *replaces* it, and the default branch is skipped entirely. Padding builders are consulted in parallel but are applied only at three call sites, which is why the same map can appear to work for one tag and silently do nothing for another.

```mermaid
flowchart TD
    A["visitElementBefore(element)"] --> B{"builders[tag]?"}
    B -- yes --> B1["builder.visitElementBefore"]
    B -- no --> C{"paddingBuilders[tag]?"}
    B1 --> C
    C -- yes --> C1["padding.visitElementBefore"]
    C -- no --> D{"block tag or<br/>builder.isBlockElement()?"}
    C1 --> D
    D -- yes --> E["push _BlockElement"]
    D -- no --> F["push _InlineElement<br/>(a-link only if no 'a' builder)"]
    E --> G["children visited..."]
    F --> G
    G --> H["visitElementAfter(element)"]
    H --> I{"block?"}
    I -- yes --> J{"builders[tag]?"}
    J -- yes --> J1["visitElementAfterWithContext<br/>?? defaultChild()"]
    J -- no --> K["built-in block wrap<br/>(li/table/blockquote/pre/hr)"]
    J1 --> K
    K --> L{"tag == 'hr'<br/>and paddingBuilders['hr']?"}
    L -- yes --> L1["wrap in Padding"]
    L -- no --> M["_addBlockChild"]
    L1 --> M
    I -- no --> N{"builders[tag]?"}
    N -- yes --> N1["replace ALL inline children<br/>with returned widget"]
    N -- no --> O{"tag == 'img'?"}
    O -- yes --> O1["Padding(paddingBuilders['img'])<br/>+ _buildImage"]
    O -- no --> P["br / th / td / a / sup defaults"]
```

Sources: [builder.dart](lib/src/builder.dart#L219-L234), [builder.dart](lib/src/builder.dart#L382-L412), [builder.dart](lib/src/builder.dart#L475-L518)

Two consequences follow directly from this ordering. First, registering a builder for `'a'` suppresses the automatic `TapGestureRecognizer` creation, and the recognizer is deliberately *not* removed from the handler stack at the closing edge so a custom link widget can still use it. Second, registering a builder for `'hr'` suppresses the `horizontalRuleDecoration` container, which is precisely why `hr` is the one tag with a dedicated padding branch outside the generic path.

Sources: [builder.dart](lib/src/builder.dart#L274-L284), [builder.dart](lib/src/builder.dart#L475-L483), [builder.dart](lib/src/builder.dart#L543-L546)

## MarkdownElementBuilder: Lifecycle and Block Semantics

`MarkdownElementBuilder` is a four-method interface in which every method has a no-op default, so a subclass overrides only the edges it needs. `isBlockElement()` is the most consequential of these: `MarkdownBuilder.build` walks the map once per build and appends every block-declaring key into the module-level `_kBlockTags` list, which is the same list `_isBlockTag` consults. Declaring a custom tag as a block is therefore what makes it participate in anonymous-block flushing, `blockSpacing` insertion, and `Wrap`-based inline layout rather than being merged into the surrounding paragraph.

| Method | Called | Return contract |
| --- | --- | --- |
| `isBlockElement()` | once per `build()` per map entry | `true` promotes the tag into `_kBlockTags` |
| `visitElementBefore(element)` | on entering the element, before children | void; use to capture attributes into builder state |
| `visitText(text, preferredStyle)` | for text nodes whose enclosing block tag is in the map | `null` falls through to default rich text |
| `visitElementAfterWithContext(context, element, preferredStyle, parentStyle)` | on leaving the element | `null` (inline) or `null` (block) falls back to `defaultChild()` |
| `visitElementAfter(element, preferredStyle)` | legacy path | `@Deprecated`; the default `visitElementAfterWithContext` forwards to it |

Sources: [widget.dart](lib/src/widget.dart#L89-L136), [builder.dart](lib/src/builder.dart#L198-L202), [builder.dart](lib/src/builder.dart#L13-L36)

The inline return-value contract contains the single most important correctness rule in the whole extension surface. When an inline builder returns a widget, `MarkdownBuilder` **clears the accumulated child list and inserts the returned widget as the sole child**, rather than overwriting `children[0]`. This is a deliberate fix for issue #132: link text such as `[_hello world](...)` is split by the parser into `[Text("_"), Text("hello world")]`, and the earlier `children[0] = child` behaviour leaked the trailing sibling into the parent so the text rendered twice. A custom inline builder must therefore return a widget that represents the *entire* element, including its text content, or that content is discarded.

Sources: [builder.dart](lib/src/builder.dart#L495-L510), [custom_syntax_test.dart](test/custom_syntax_test.dart#L170-L200)

For block builders the fallback is `defaultChild()`, which wraps the collected children in a `Column` with `crossAxisAlignment` driven by `fitContent`, or a `SizedBox` when there are no children. Returning `null` from a block builder is thus a meaningful "keep the children, drop my wrapper" signal, whereas returning `null` from an inline builder means "keep default inline behaviour".

Sources: [builder.dart](lib/src/builder.dart#L392-L411)

Because `visitElementAfterWithContext` receives both `preferredStyle` (the style sheet entry for the tag) and `parentStyle` (the enclosing inline style), it is the correct override for anything that must inherit typography, such as the inline-colour builder that reproduces the parent's `fontSize` while overriding only `color`.

Sources: [builder.dart](lib/src/builder.dart#L404-L410), [builder.dart](lib/src/builder.dart#L496-L501), [custom_syntax_test.dart](test/custom_syntax_test.dart#L308-L329)

## MarkdownPaddingBuilder: Three Application Sites Only

`MarkdownPaddingBuilder` is a two-method interface with a much narrower reach than its symmetric naming suggests. `visitElementBefore` exists so a single builder instance can make its padding decision from the element's attributes or children, and `getPadding()` is then read at exactly three places.

| Application site | Condition | Effect |
| --- | --- | --- |
| anonymous block flush | `_isBlockTag(_currentBlockTag)` is true | replaces the style sheet's `pPadding`/`h1Padding`… for the wrapping `Padding` |
| `hr` closing edge | `tag == 'hr'` and map contains `'hr'` | wraps the rule widget in `Padding` |
| `img` closing edge | inline branch, `tag == 'img'` | wraps the image via `_buildPadding`, skipped when padding is zero |

Sources: [widget.dart](lib/src/widget.dart#L605-L613), [builder.dart](lib/src/builder.dart#L481-L483), [builder.dart](lib/src/builder.dart#L511-L518), [builder.dart](lib/src/builder.dart#L747-L772), [builder.dart](lib/src/builder.dart#L712-L718)

The precision point advanced callers get wrong most often: in the inline branch `padding` is computed for *every* tagged inline element, but it is consumed only inside the `img` branch. Registering a padding builder for an inline formatting tag such as `'strong'` or `'em'` has no visible effect; the padding observed around such text comes from the enclosing block's `p` entry. The `padding_test.dart` expectations make this legible — four `Padding` widgets appear for a document containing a paragraph, a header, bold text, and an image, and the third one is the paragraph padding applied to the anonymous block, not the `strong` entry.

Sources: [builder.dart](lib/src/builder.dart#L486-L518), [padding_test.dart](test/padding_test.dart#L16-L41)

The stateful pattern is the idiomatic way to make padding conditional. `CustomPaddingBuilder` in the wrap-alignment demo flips an internal flag in `visitElementBefore` based on whether the paragraph's single child is an `img`, and `getPadding` returns zero in that case — a decision that is impossible to express through the style sheet alone.

Sources: [wrap_alignment_demo.dart](example/lib/demos/wrap_alignment_demo.dart#L145-L168)

## Image Builder: Signature Asymmetry and Resolution Path

`_buildImage` first parses the `src` attribute, splitting on `#` so that `![alt](path#100x50)` yields `width` and `height`. Those two values are passed to `kDefaultImageBuilder` but **not** to a custom `imageBuilder`, whose signature is `(Uri uri, String? title, String? alt)`. A custom image builder that needs the `#WxH` dimensions must re-parse them from the URI itself, or accept that the fragment arrives embedded in `uri`.

Sources: [builder.dart](lib/src/builder.dart#L601-L629), [widget.dart](lib/src/widget.dart#L37-L40)

When the image sits inside a link, the returned widget is wrapped in a `GestureDetector` reusing the last link recognizer's `onTap`, so custom images remain tappable without any extra work. The default builder is a conditional import: the IO variant resolves `http`/`https` to `Image.network`, `data:` to memory or text, `resource:` to `Image.asset`, and everything else to `Image.file` relative to `imageDirectory`, while the web variant resolves the fallback relative path through `p.join(p.current, …)` and `Image.network`. Both variants route failures to `kDefaultImageErrorWidgetBuilder`, which returns an empty `SizedBox`.

Sources: [builder.dart](lib/src/builder.dart#L631-L636), [_functions_io.dart](lib/src/_functions_io.dart#L21-L67), [_functions_web.dart](lib/src/_functions_web.dart#L22-L71)

Note the precedence interaction: a `builders['img']` entry wins over both `imageBuilder` and the default, because the `builders.containsKey(tag)` check precedes the `tag == 'img'` branch. The test suite exploits this to replace the image with a `Text` widget and assert that no `Image` is instantiated at all.

Sources: [builder.dart](lib/src/builder.dart#L495-L518), [custom_syntax_test.dart](test/custom_syntax_test.dart#L156-L168)

## Bullet and Checkbox Builders: Parameter Semantics

`_buildBullet` derives its parameters from the traversal state rather than from the element, which makes the mapping worth internalising. `index` is `_blocks.last.nextListIndex`, a per-block counter incremented by `_addBlockChild`, so it counts *rendered blocks* in the current block and is `0`-based — the default ordered rendering is what adds the `+ 1`. `nestLevel` is `_listIndents.length - 1`, and `style` distinguishes `ul` from `ol`. Whatever the builder returns is wrapped in `styleSheet.listBulletPadding` and then placed inside a `SizedBox` whose width is `listIndent + listBulletPadding.left + listBulletPadding.right`, so a custom bullet cannot change the gutter width, only its content.

Sources: [builder.dart](lib/src/builder.dart#L653-L681), [builder.dart](lib/src/builder.dart#L438-L442), [widget.dart](lib/src/widget.dart#L52-L78), [list_test.dart](test/list_test.dart#L51-L73)

Task list items bypass `bulletBuilder` entirely: if the first child is an `md.Element` carrying `type == 'checkbox'`, `_buildCheckbox` is used and the bullet callback is never invoked. A caller who needs custom markers on task lists must implement `checkboxBuilder` as well. The default checkbox is an `Icon` sized and coloured from `styleSheet.checkbox`.

Sources: [builder.dart](lib/src/builder.dart#L416-L428), [builder.dart](lib/src/builder.dart#L639-L651), [list_test.dart](test/list_test.dart#L167-L176)

The nesting-aware demo shows the intended use of `nestLevel`: ordered bullets are rendered as `'${nestLevel}-${index + 1}.'` inside a `FittedBox`, producing hierarchical numbering that the default renderer cannot express.

Sources: [custom_bullet_list_demo.dart](example/lib/demos/custom_bullet_list_demo.dart#L67-L82)

## Composition Recipes

| Goal | Hooks to combine | Constraint to respect |
| --- | --- | --- |
| New inline syntax with custom widget | `inlineSyntaxes` + `builders[tag]` | return the whole element's widget; children are cleared |
| New block-level construct | `blockSyntaxes` + `builders[tag]` with `isBlockElement() => true` | block promotion mutates global `_kBlockTags` on every build |
| Restyle an existing tag's widget | `builders[tag]` only | default decoration for `hr`/`img`/`a` is suppressed |
| Adjust spacing of `p`…`h6`, `hr`, `img` | `paddingBuilders` | inline formatting tags are ignored |
| Custom image content or CDN | `imageBuilder` (+ `imageDirectory` for defaults) | `#WxH` is not forwarded |
| Custom list markers | `bulletBuilder` (+ `checkboxBuilder` for task lists) | gutter width fixed by style sheet |
| Context-aware rendering | `visitElementAfterWithContext` | preferred over the deprecated `visitElementAfter` |

Sources: [widget.dart](lib/src/widget.dart#L89-L136), [widget.dart](lib/src/widget.dart#L293-L317), [custom_syntax_test.dart](test/custom_syntax_test.dart#L33-L71), [horizontal_rule_test.dart](test/horizontal_rule_test.dart#L65-L92)

## Verifying a Custom Builder

The existing suites are the fastest verification harness because each hook already has a minimal assertion pattern: `custom_syntax_test.dart` for element builders across inline, block, `img`, and `a` tags; `padding_test.dart` and `horizontal_rule_test.dart` for padding; `image_test.dart` for `imageBuilder` with a mocked asset bundle; and `list_test.dart` for bullet and checkbox parameters. Builders that create `TapGestureRecognizer` instances are responsible for their own disposal — the framework only disposes recognizers it created through `createLink`, so tests register `addTearDown(recognizer.dispose)`.

Sources: [custom_syntax_test.dart](test/custom_syntax_test.dart#L15-L201), [padding_test.dart](test/padding_test.dart#L14-L42), [image_test.dart](test/image_test.dart#L309-L346), [list_test.dart](test/list_test.dart#L51-L176), [widget.dart](lib/src/widget.dart#L409-L430), [custom_syntax_test.dart](test/custom_syntax_test.dart#L247-L254)

## Where to Go Next

Pairing these builders with the parser-side hooks is covered in [Custom Markdown Syntaxes and Extension Sets](11-custom-markdown-syntaxes-and-extension-sets), which owns the `blockSyntaxes`/`inlineSyntaxes`/`extensionSet` half of the pipeline. For the traversal mechanics that make the dispatch order above meaningful, read [AST Traversal and Widget Construction](7-ast-traversal-and-widget-construction) and [Block, Inline, and Table Layout Mechanics](8-block-inline-and-table-layout-mechanics). Padding that is *not* builder-driven — the `pPadding`, `h1Padding`, `listIndent`, and `listBulletPadding` values referenced throughout — is resolved in [MarkdownStyleSheet Construction, Copying, and Merging](10-markdownstylesheet-construction-copying-and-merging). Working demos for every hook live in the example app, catalogued in [Exploring the Example Application and Demos](4-exploring-the-example-application-and-demos), and the test-side patterns are detailed in [Unit, Golden, and On-Device Integration Test Suites](13-unit-golden-and-on-device-integration-test-suites).