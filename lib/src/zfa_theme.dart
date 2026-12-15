import 'package:flutter/widgets.dart';
import 'package:zuraffa_ui/dynamic_ui.dart';
import 'package:zuraffa_ui/zuraffa_ui.dart';

import 'style_sheet.dart';

/// The semantic v8 theme tokens in scope at [context], if any.
///
/// A host can provide a resolved token set directly through [ZfaThemeScope].
/// When it does not, the tokens are derived from the ambient [ZfaTheme] (the
/// Shad theme a v8 app shell mounts). Outside a v8 theme both are absent and
/// this returns null, so callers keep their pre-v8 fallback unchanged.
ZfaThemeTokens? zfaThemeTokensOf(BuildContext context) {
  final ZfaThemeTokens? scoped = ZfaThemeScope.maybeOf(context);
  if (scoped != null) {
    return scoped;
  }
  final ZfaThemeData? theme = ZfaTheme.maybeOf(context);
  return theme == null ? null : ZfaThemeTokens.fromThemeData(theme);
}

/// The Markdown style sheet resolved from the v8 theme in scope at [context],
/// or null when the tree carries no v8 theme.
MarkdownStyleSheet? zfaMarkdownStyleSheetOf(BuildContext context) {
  final ZfaThemeTokens? tokens = zfaThemeTokensOf(context);
  return tokens == null ? null : MarkdownStyleSheet.fromZfaTokens(tokens);
}
