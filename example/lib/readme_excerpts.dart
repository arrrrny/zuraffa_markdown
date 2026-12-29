// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

// #docregion CreateMarkdownWithEmojiExtension
import 'package:markdown/markdown.dart' as md;

// #enddocregion CreateMarkdownWithEmojiExtension

/// Create a simple `Markdown` wdget.
void createMarkdown() {
  const String markdownSource = '';

  // #docregion CreateMarkdown
  const Markdown(data: markdownSource);
  // #enddocregion CreateMarkdown
}

/// Show Markdown inside a dialog.
// #docregion ShowMarkdownDialog
Future<void> showMarkdownDialog(BuildContext context, String markdownSource) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: const Text('Markdown'),
      content: SingleChildScrollView(child: MarkdownBody(data: markdownSource)),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
// #enddocregion ShowMarkdownDialog

/// Call `showMarkdownDialog` with the Markdown source to display.
// #docregion ShowMarkdownDialogCall
void openMarkdownDialog(BuildContext context) =>
    showMarkdownDialog(context, '# Hello\n\nA **bold** statement.');
// #enddocregion ShowMarkdownDialogCall

/// Create a simple `MarkdownBody` widget.
void createMarkdownBody() {
  const String markdownSource = '';

  // #docregion CreateMarkdownBody
  const MarkdownBody(data: markdownSource);
  // #enddocregion CreateMarkdownBody
}

/// Create a simple `Markdown` widget with an emoji.
void createMarkdownWithEmoji() {
  final ScrollController controller = ScrollController();

  // #docregion CreateMarkdownWithEmoji
  Markdown(
    controller: controller,
    selectable: true,
    data: 'Insert emoji here😀 ',
  );
  // #enddocregion CreateMarkdownWithEmoji
}

/// Create a simple `Markdown` widget with an emoji extension.
void createMarkdownWithEmojiExtension() {
  final ScrollController controller = ScrollController();

  // #docregion CreateMarkdownWithEmojiExtension
  Markdown(
    controller: controller,
    selectable: true,
    data: 'Insert emoji :smiley: here',
    extensionSet: md.ExtensionSet(
      md.ExtensionSet.gitHubFlavored.blockSyntaxes,
      <md.InlineSyntax>[
        md.EmojiSyntax(),
        ...md.ExtensionSet.gitHubFlavored.inlineSyntaxes,
      ],
    ),
  );
  // #enddocregion CreateMarkdownWithEmojiExtension
}
