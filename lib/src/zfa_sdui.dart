import 'package:flutter/widgets.dart';
import 'package:zuraffa_ui/dynamic_ui.dart';

import 'style_sheet.dart';
import 'widget.dart';
import 'zfa_theme.dart';

/// The slot id the v8 SDUI registry mounts a Markdown document under.
///
/// The id is the wire contract: a host registers this slot once, and a
/// `SlotUiNode` whose `slotName` is this value renders its `data` param as
/// Markdown. It is deliberately stable and namespaced under the package.
const String zfaMarkdownSlotName = 'zuraffa.markdown';

/// Registers the Markdown renderer on [registry] under [zfaMarkdownSlotName].
///
/// A `SlotUiNode` is the v8 AST's only door from wire data to native code, so
/// a Markdown payload arrives as a slot instead of a new node type:
///
/// ```dart
/// final registry = ZfaWidgetRegistry.defaultRegistry();
/// registerZfaMarkdownSlots(registry);
/// ```
void registerZfaMarkdownSlots(ZfaWidgetRegistry registry) {
  registry.registerSlot(zfaMarkdownSlotName, (UiRenderContext context, SlotUiNode node) {
    return ZfaMarkdownSlot(node: node);
  });
}

/// Renders a [SlotUiNode]'s Markdown payload with the package's v8 theming.
///
/// The node's typed params are read through [ZfaSlotParams], so a mistyped
/// wire value is null, never a cast error:
///
/// - `data` (String, required) - the Markdown document; absent renders nothing.
/// - `selectable` (bool, default false) - enables text selection.
///
/// When a v8 theme is in scope ([ZfaThemeScope] or [ZfaTheme]) its semantic
/// tokens style the document through [MarkdownStyleSheet.fromZfaTokens];
/// otherwise the usual theme-family fallback applies.
class ZfaMarkdownSlot extends StatelessWidget {
  /// Creates a Markdown renderer for one slot node.
  const ZfaMarkdownSlot({super.key, required this.node});

  /// The slot node carrying the Markdown payload.
  final SlotUiNode node;

  @override
  Widget build(BuildContext context) {
    final String? data = node.stringParam('data');
    if (data == null) {
      return const SizedBox.shrink();
    }
    final MarkdownStyleSheet? zfa = zfaMarkdownStyleSheetOf(context);
    return MarkdownBody(data: data, selectable: node.boolParam('selectable') ?? false, styleSheet: zfa);
  }
}
