// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_markdown/zuraffa_markdown.dart';

import '../shared/markdown_demo_widget.dart';

// ignore_for_file: public_member_api_docs
// ignore_for_file: avoid_implementing_value_types

const String _data = '''
# URL Parameters in Links
---
A link's `href` reaches `onTapLink` verbatim, so you can carry your own data in
it as URL parameters and read it back with `Uri.queryParameters`.

- [Open the report](app://reports?id=42&tab=summary)
- [Filter the list](app://reports/list?status=open&owner=zuraffa)
- [A web link with parameters](https://flutter.dev/docs?lang=en#getting-started)

Tap any link above: the demo shows the parsed URI and every parameter.
''';

const String _notes = '''
# Link URL Parameters Demo
---

## Overview

`Markdown` links are not followed automatically: the `onTapLink` callback
receives the link's text, its `href`, and its title. Because the `href` arrives
verbatim, it can carry application data as ordinary URL parameters.

## Usage

Read the parameters with the `Uri` class from `dart:core` instead of splitting
the href yourself: `Uri` percent-decodes the values for you.

```dart
Markdown(
  data: '[Open the report](app://reports?id=42&tab=summary)',
  onTapLink: (String text, String? href, String title) {
    if (href == null) return;
    final Uri uri = Uri.parse(href);
    final String? id = uri.queryParameters['id'];   // '42'
    final String? tab = uri.queryParameters['tab']; // 'summary'
    // Route on uri.host ('reports') and the decoded parameters.
  },
);
```

`Uri.queryParameters` keeps the last value of a repeated parameter;
`Uri.queryParametersAll` returns every value of one.
''';

class LinkParametersDemo extends StatelessWidget implements MarkdownDemoWidget {
  const LinkParametersDemo({super.key});

  static const String _title = 'Link URL Parameters Demo';

  @override
  String get title => _title;

  @override
  String get description =>
      'Shows how URL parameters in a Markdown link href reach '
      'onTapLink, where Uri.queryParameters reads them back.';

  @override
  Future<String> get data => Future<String>.value(_data);

  @override
  Future<String> get notes => Future<String>.value(_notes);

  void _handleTap(
    BuildContext context,
    String text,
    String? href,
    String title,
  ) {
    final Uri? uri = href == null ? null : Uri.tryParse(href);
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Link tapped'),
        content: SingleChildScrollView(
          child: ListBody(
            children: <Widget>[
              Text('Link text: $text'),
              if (title.isNotEmpty) Text('title: $title'),
              Text('href: $href'),
              if (uri != null) ...[
                Text('scheme: ${uri.scheme}'),
                Text('host: ${uri.host}'),
                Text('path: ${uri.path}'),
                for (final MapEntry<String, String> entry
                    in uri.queryParameters.entries)
                  Text('${entry.key} = ${entry.value}'),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Markdown(
      data: _data,
      onTapLink: (String text, String? href, String title) =>
          _handleTap(context, text, href, title),
    );
  }
}
