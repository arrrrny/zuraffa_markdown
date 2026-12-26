// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' as sdk_material;
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:markdown/markdown.dart' as md;

import '../zuraffa_markdown.dart';
import '_functions_io.dart' if (dart.library.js_interop) '_functions_web.dart';
import 'anchor.dart';

// The library root for the widget layer. Every declaration lives in a
// cohesive `part` under `lib/src/widget/`; this file stays the single
// library so no public import path, exported symbol, or API signature moves.
part 'widget/definitions.dart';
part 'widget/markdown_widget.dart';
part 'widget/widget_state.dart';
part 'widget/anchor_scroller.dart';
part 'widget/markdown_widgets.dart';
part 'widget/syntaxes.dart';
